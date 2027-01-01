import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'talktofit_http.dart';

/// Upstream release the animation files are pinned to.
const talkToFitDataVersion = 'v2.2.4';

/// Raw GitHub URL of the pinned `data/` folder.
final talkToFitDataUrl = Uri.parse(
  'https://raw.githubusercontent.com/cihataykas/talktofit-3d-exercises/'
  '$talkToFitDataVersion/data/',
);

/// Which body model an exercise is played on. [key] is the file name part used
/// upstream (`clips/<id>-male.bin`, `skins/male.jpg`).
enum TalkToFitBody {
  male,
  female;

  String get key => name;
}

// ---------------------------------------------------------------------------
// Errors. Distinct types so the UI and tests can tell them apart.
// ---------------------------------------------------------------------------

sealed class TalkToFitException implements Exception {
  const TalkToFitException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The device could not reach the server (offline, no DNS, refused).
class TalkToFitNoConnectionException extends TalkToFitException {
  const TalkToFitNoConnectionException(super.message);
}

/// The server answered with something other than 200.
class TalkToFitServerException extends TalkToFitException {
  TalkToFitServerException(this.path, this.statusCode)
    : super('$path answered with HTTP $statusCode');

  final String path;
  final int statusCode;
}

/// A file arrived or sits on disk with fewer (or more) bytes than expected.
class TalkToFitIncompleteFileException extends TalkToFitException {
  TalkToFitIncompleteFileException(this.path, {this.expected, this.actual})
    : super(
        '$path is incomplete'
        '${expected == null ? '' : ' (expected $expected bytes, got $actual)'}',
      );

  final String path;
  final int? expected;
  final int? actual;
}

/// A file is complete but is not what the downloader expects (bad header,
/// unsafe name, wrong format).
class TalkToFitInvalidDataException extends TalkToFitException {
  const TalkToFitInvalidDataException(super.message);
}

/// Anything else: disk full, TLS failure, timeout, bug.
class TalkToFitUnknownException extends TalkToFitException {
  TalkToFitUnknownException(this.cause) : super('Unexpected error: $cause');

  final Object cause;
}

// ---------------------------------------------------------------------------
// States returned to the UI.
// ---------------------------------------------------------------------------

sealed class TalkToFitState extends Equatable {
  const TalkToFitState();

  @override
  List<Object?> get props => const [];
}

/// Every file of the exercise is on disk. Point the player at
/// [dataDirectory], which has the upstream `data/` layout.
class TalkToFitReady extends TalkToFitState {
  const TalkToFitReady(this.dataDirectory);

  final String dataDirectory;

  @override
  List<Object?> get props => [dataDirectory];
}

/// [progress] is 0..1 and never goes backwards.
class TalkToFitDownloading extends TalkToFitState {
  const TalkToFitDownloading(this.progress);

  final double progress;

  @override
  List<Object?> get props => [progress];
}

/// Server or unknown error. The UI shows this every time, no silent retry.
class TalkToFitFailedOpen extends TalkToFitState {
  const TalkToFitFailedOpen(this.error);

  final TalkToFitException error;

  @override
  List<Object?> get props => [error.runtimeType, error.message];
}

/// Offline and the exercise is not (completely) cached.
class TalkToFitNoConnection extends TalkToFitState {
  const TalkToFitNoConnection(this.error);

  final TalkToFitNoConnectionException error;

  @override
  List<Object?> get props => [error.message];
}

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

/// Downloads one exercise (clip for one body, plus the shared skin, rig and
/// equipment it names) on demand and keeps it in a cache folder.
///
/// * The cache lives in [cacheRoot], which the caller must choose outside the
///   SQLite folder and outside the folder "Export data" writes to, so backups
///   never carry animation files. The cache has no size limit.
/// * Files are written to `<name>.<session>.part`, checked, then renamed. A
///   file under its real name is therefore complete.
/// * Each [open] starts from the cache. A complete exercise makes no network
///   call. There is no background retry: the next [open] retries.
class TalkToFitDownloadService {
  TalkToFitDownloadService({
    required Directory cacheRoot,
    required TalkToFitHttpClient httpClient,
    Uri? baseUrl,
    this.idleTimeout = const Duration(seconds: 30),
  }) : dataDirectory = Directory('${cacheRoot.path}/$talkToFitDataVersion'),
       _http = httpClient,
       baseUrl = baseUrl ?? talkToFitDataUrl;

  /// Folder with the upstream `data/` layout. Versioned, so a new upstream pin
  /// never mixes with old files.
  final Directory dataDirectory;
  final Uri baseUrl;

  /// A transfer that receives nothing for this long fails.
  final Duration idleTimeout;

  final TalkToFitHttpClient _http;
  int _sessions = 0;
  int _nextSession = 0;

  /// Starts opening [exerciseId] on [body]. Listen to [TalkToFitDownload.states]
  /// and call [TalkToFitDownload.cancel] when the user leaves the exercise.
  TalkToFitDownload open(String exerciseId, TalkToFitBody body) =>
      TalkToFitDownload._(this, exerciseId, body, _nextSession++);
}

/// One [TalkToFitDownloadService.open] call.
class TalkToFitDownload {
  TalkToFitDownload._(this._service, this.exerciseId, this.body, this._id) {
    _result = _run();
  }

  final TalkToFitDownloadService _service;
  final String exerciseId;
  final TalkToFitBody body;
  final int _id;

  final _controller = StreamController<TalkToFitState>();
  final _cancelSignal = Completer<void>();
  final _temps = <File>{};
  late final Future<TalkToFitState?> _result;

  bool _cancelled = false;
  bool _started = false;
  int _total = 0;
  int _done = 0;
  double _lastProgress = 0;

  /// Downloading states, then exactly one of ready, failedOpen or noConnection.
  /// Closes without a final state when cancelled.
  Stream<TalkToFitState> get states => _controller.stream;

  /// The final state, or null when the download was cancelled.
  Future<TalkToFitState?> get result => _result;

  /// Stops the transfer, deletes partial files and closes [states]. Completes
  /// once no `.part` file of this session is left.
  Future<void> cancel() async {
    if (!_cancelled) {
      _cancelled = true;
      _cancelSignal.complete();
    }
    await _result;
  }

  Future<TalkToFitState?> _run() async {
    _service._sessions++;
    TalkToFitState? terminal;
    try {
      _checkName(exerciseId);
      await _service.dataDirectory.create(recursive: true);
      if (_service._sessions == 1) await _sweepPartFiles();
      terminal = await _openFiles();
    } on _Cancelled {
      terminal = null;
    } on TalkToFitNoConnectionException catch (e) {
      terminal = TalkToFitNoConnection(e);
    } on TalkToFitException catch (e) {
      terminal = TalkToFitFailedOpen(e);
    } on SocketException catch (e) {
      terminal = TalkToFitNoConnection(
        TalkToFitNoConnectionException(e.message),
      );
    } catch (e) {
      terminal = TalkToFitFailedOpen(TalkToFitUnknownException(e));
    } finally {
      await _deleteTemps();
      _service._sessions--;
    }
    if (_cancelled) terminal = null;
    if (terminal != null) _controller.add(terminal);
    unawaited(_controller.close());
    return terminal;
  }

  /// Walks the list of files. Files already complete on disk are skipped, so
  /// a fully cached exercise never touches the network.
  Future<TalkToFitState> _openFiles() async {
    await _ensure('catalog.json', _checkCatalog);

    final header = await _ensure(
      'clips/$exerciseId-${body.key}.bin',
      _checkClip,
    );
    final equipment = header.equipment.toList()..sort();

    _total = 2 + 1 + 2 + 2 * equipment.length;
    _done = 2;
    _progress(0);

    await _ensure('skins/${body.key}.jpg', _checkSkin);
    await _ensureShared('rigs/${header.rig}');
    for (final name in equipment) {
      await _ensureShared('equipment/$name');
    }
    return TalkToFitReady(_service.dataDirectory.path);
  }

  Future<void> _ensureShared(String stem) async {
    final layoutEnd = await _ensure('$stem.json', _checkSharedJson);
    await _ensure('$stem.bin', (file) => _checkSharedBin(file, layoutEnd));
  }

  // --- one file ------------------------------------------------------------

  Future<T> _ensure<T>(
    String path,
    Future<T> Function(File file) validate,
  ) async {
    final target = File('${_service.dataDirectory.path}/$path');
    if (await _guard(target.exists())) {
      try {
        final value = await _guard(validate(target));
        _fileDone();
        return value;
      } on TalkToFitException {
        // A broken file under its real name: fetch it again.
      } on FileSystemException {
        // Unreadable: fetch it again.
      }
    }

    if (!_started) {
      _started = true;
      _emitProgress();
    }
    final temp = File('${target.path}.$_id.part');
    _temps.add(temp);
    try {
      await _guard(temp.parent.create(recursive: true));
      await _download(path, temp);
      final value = await _guard(validate(temp));
      _throwIfCancelled();
      await temp.rename(target.path);
      _fileDone();
      return value;
    } finally {
      _temps.remove(temp);
      await _deleteFile(temp);
    }
  }

  Future<void> _download(String path, File temp) async {
    final future = _service._http.get(_service.baseUrl.resolve(path));
    final TalkToFitHttpResponse response;
    try {
      response = await _guard(future);
    } on _Cancelled {
      // The response may still arrive. Abort it when it does.
      unawaited(
        future.then<void>(
          (straggler) => straggler.body.listen(null).cancel(),
          onError: (_) {},
        ),
      );
      rethrow;
    }

    if (response.statusCode != 200) {
      unawaited(response.body.listen(null).cancel());
      throw TalkToFitServerException(path, response.statusCode);
    }

    final sink = temp.openWrite();
    final finished = Completer<void>();
    var received = 0;
    final expected = response.contentLength;
    final subscription = response.body
        .timeout(_service.idleTimeout)
        .listen(
          (chunk) {
            sink.add(chunk);
            received += chunk.length;
            if (expected != null && expected > 0) {
              _progress(received / expected);
            }
          },
          onError: (Object error, StackTrace stack) {
            if (!finished.isCompleted) finished.completeError(error, stack);
          },
          onDone: () {
            if (!finished.isCompleted) finished.complete();
          },
          cancelOnError: true,
        );
    try {
      await _guard(finished.future);
    } finally {
      await subscription.cancel();
      try {
        await sink.close();
      } catch (_) {
        // The real error, if any, is already being thrown.
      }
    }

    if (expected != null && received != expected) {
      throw TalkToFitIncompleteFileException(
        path,
        expected: expected,
        actual: received,
      );
    }
  }

  // --- validation ----------------------------------------------------------

  Future<void> _checkCatalog(File file) async {
    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    if (!text.startsWith('[') || !text.endsWith(']')) {
      throw TalkToFitIncompleteFileException(file.path);
    }
  }

  Future<_ClipHeader> _checkClip(File file) async =>
      _ClipHeader.parse(file.path, await file.readAsBytes());

  Future<void> _checkSkin(File file) async {
    final bytes = await file.readAsBytes();
    final isJpeg =
        bytes.length > 4 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[bytes.length - 2] == 0xFF &&
        bytes[bytes.length - 1] == 0xD9;
    if (!isJpeg) throw TalkToFitIncompleteFileException(file.path);
  }

  /// Returns the payload size the matching `.bin` must have.
  Future<int> _checkSharedJson(File file) async {
    final Object? json;
    try {
      json = jsonDecode(await file.readAsString());
    } on FormatException {
      throw TalkToFitIncompleteFileException(file.path);
    }
    if (json is! Map<String, dynamic>) {
      throw TalkToFitInvalidDataException('${file.path} is not an object');
    }
    return _layoutEnd(file.path, json['layout']);
  }

  Future<void> _checkSharedBin(File file, int layoutEnd) async {
    final length = await file.length();
    if (!_sizeMatches(length, layoutEnd)) {
      throw TalkToFitIncompleteFileException(
        file.path,
        expected: layoutEnd,
        actual: length,
      );
    }
  }

  // --- helpers -------------------------------------------------------------

  void _fileDone() {
    if (_total == 0) return;
    _done++;
    if (_started) _progress(0);
  }

  /// [current] is the share (0..1) of the file being downloaded.
  void _progress(double current) {
    if (!_started || _total == 0) return;
    final value = ((_done + current.clamp(0.0, 1.0)) / _total).clamp(0.0, 1.0);
    if (value - _lastProgress >= 0.01 || (value == 1 && _lastProgress < 1)) {
      _lastProgress = value;
      _emitProgress();
    }
  }

  void _emitProgress() {
    if (_cancelled || _controller.isClosed) return;
    _controller.add(TalkToFitDownloading(_lastProgress));
  }

  void _throwIfCancelled() {
    if (_cancelled) throw _Cancelled();
  }

  /// Completes with [future], or throws [_Cancelled] as soon as [cancel] is
  /// called, without waiting for [future].
  Future<T> _guard<T>(Future<T> future) {
    _throwIfCancelled();
    return Future.any<T>([
      future,
      _cancelSignal.future.then<T>((_) => throw _Cancelled()),
    ]);
  }

  Future<void> _deleteTemps() async {
    for (final temp in _temps.toList()) {
      await _deleteFile(temp);
    }
    _temps.clear();
  }

  static Future<void> _deleteFile(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Nothing more to do. It is swept on the next open.
    }
  }

  /// Leftovers of an app kill. Only safe when no other session is writing.
  Future<void> _sweepPartFiles() async {
    try {
      await for (final entity in _service.dataDirectory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File && entity.path.endsWith('.part')) {
          await _deleteFile(entity);
        }
      }
    } on FileSystemException {
      // Best effort.
    }
  }

  static final _safeName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  static void _checkName(String name) {
    if (!_safeName.hasMatch(name) || name.contains('..')) {
      throw TalkToFitInvalidDataException('Unsafe file name: $name');
    }
  }
}

class _Cancelled implements Exception {}

/// Padding after the last array is at most this long.
const _maxPadding = 16;

bool _sizeMatches(int length, int expected) =>
    length >= expected && length - expected < _maxPadding;

/// The end of the last array named in a `layout` (`name: [offset, bytes]`).
int _layoutEnd(String path, Object? layout) {
  if (layout is! Map || layout.isEmpty) {
    throw TalkToFitInvalidDataException('$path has no layout');
  }
  var end = 0;
  for (final entry in layout.values) {
    if (entry is! List ||
        entry.length != 2 ||
        entry[0] is! int ||
        entry[1] is! int) {
      throw TalkToFitInvalidDataException('$path has a bad layout entry');
    }
    final last = (entry[0] as int) + (entry[1] as int);
    if (last > end) end = last;
  }
  return end;
}

/// What a clip (`TTF1` file) says about itself: the rig and equipment it needs
/// and how long the whole file must be.
class _ClipHeader {
  _ClipHeader(this.rig, this.equipment);

  final String rig;
  final Set<String> equipment;

  static _ClipHeader parse(String path, Uint8List bytes) {
    if (bytes.length < 8) throw TalkToFitIncompleteFileException(path);
    if (String.fromCharCodes(bytes, 0, 4) != 'TTF1') {
      throw TalkToFitInvalidDataException('$path is not a TTF1 clip');
    }
    final payloadStart = ByteData.sublistView(
      bytes,
      4,
      8,
    ).getUint32(0, Endian.little);
    if (payloadStart < 8 || payloadStart > bytes.length) {
      throw TalkToFitIncompleteFileException(path, actual: bytes.length);
    }

    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes.sublist(8, payloadStart)));
    } on FormatException {
      throw TalkToFitInvalidDataException('$path has a bad header');
    }
    if (json is! Map<String, dynamic>) {
      throw TalkToFitInvalidDataException('$path has a bad header');
    }

    final expected = payloadStart + _layoutEnd(path, json['layout']);
    if (!_sizeMatches(bytes.length, expected)) {
      throw TalkToFitIncompleteFileException(
        path,
        expected: expected,
        actual: bytes.length,
      );
    }

    final rig = json['rig'];
    if (rig is! String) {
      throw TalkToFitInvalidDataException('$path names no rig');
    }
    TalkToFitDownload._checkName(rig);

    // Same list the upstream Android player loads: stationary, prop, pieces
    // and rigid parts are all files in `equipment/`.
    final names = <String>{
      ..._names(json['stationary']),
      ..._names(json['prop']),
      ..._names(json['pieces']),
      ..._names(json['rigid']),
    };
    for (final name in names) {
      TalkToFitDownload._checkName(name);
    }
    return _ClipHeader(rig, names);
  }

  /// A name, a list of names, or a list of `[name, x, y, ...]` entries.
  static Iterable<String> _names(Object? value) sync* {
    if (value is String) {
      yield value;
    } else if (value is List) {
      for (final item in value) {
        if (item is String) {
          yield item;
        } else if (item is List && item.isNotEmpty && item.first is String) {
          yield item.first as String;
        } else if (item is Map && item['name'] is String) {
          yield item['name'] as String;
        }
      }
    }
  }
}
