import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:fitsanny/services/talktofit/talktofit_http.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'test-squat';

/// A clip in the upstream `TTF1` format, padded like the real files.
Uint8List _clip({
  String rig = 'body-test-male',
  int payload = 1000,
  String? badRig,
}) {
  final header = jsonEncode({
    'rig': badRig ?? rig,
    'prop': 'bar-test',
    'pieces': [
      ['bench-test', 0, 0, 0, 0, 0, 0, 1],
    ],
    'rigid': ['plate-test'],
    'layout': {
      'good': [0, payload - 100],
      'bar': [payload - 100, 100],
    },
  });
  final bodyBytes = utf8.encode(header);
  final payloadStart = ((8 + bodyBytes.length) / 16).ceil() * 16;
  final bytes = Uint8List(payloadStart + payload);
  bytes.setAll(0, utf8.encode('TTF1'));
  ByteData.sublistView(bytes).setUint32(4, payloadStart, Endian.little);
  bytes.fillRange(8, payloadStart, 0x20);
  bytes.setAll(8, bodyBytes);
  return bytes;
}

Uint8List _sharedJson(int binBytes) => Uint8List.fromList(
  utf8.encode(
    jsonEncode({
      'layout': {
        'a': [0, binBytes ~/ 2],
        'b': [binBytes ~/ 2, binBytes - binBytes ~/ 2],
      },
    }),
  ),
);

/// Like the real files, the `.bin` is padded by a few bytes.
Uint8List _sharedBin(int binBytes) => Uint8List(binBytes + 2);

Map<String, Uint8List> _serverFiles() {
  final files = <String, Uint8List>{
    'catalog.json': Uint8List.fromList(utf8.encode('[{"id":"$_id"}]')),
    'clips/$_id-male.bin': _clip(),
    'skins/male.jpg': Uint8List.fromList([0xFF, 0xD8, 1, 2, 3, 4, 0xFF, 0xD9]),
  };
  for (final entry in {
    'rigs/body-test-male': 3000,
    'equipment/bar-test': 2000,
    'equipment/bench-test': 1500,
    'equipment/plate-test': 1200,
  }.entries) {
    files['${entry.key}.json'] = _sharedJson(entry.value);
    files['${entry.key}.bin'] = _sharedBin(entry.value);
  }
  return files;
}

/// 11 files for [_serverFiles]: catalog, clip, skin, rig x2, 3 equipment x2.
const _fileCount = 11;

typedef _Intercept = FutureOr<TalkToFitHttpResponse?> Function(String path);

class _FakeHttp implements TalkToFitHttpClient {
  _FakeHttp(this.files);

  final Map<String, Uint8List> files;
  final requests = <String>[];
  _Intercept? intercept;

  @override
  Future<TalkToFitHttpResponse> get(Uri url) async {
    expect(
      url.toString(),
      startsWith(
        'https://raw.githubusercontent.com/cihataykas/talktofit-3d-exercises/'
        'v2.2.4/data/',
      ),
    );
    final path = url.toString().split('/v2.2.4/data/').last;
    requests.add(path);
    final custom = await intercept?.call(path);
    if (custom != null) return custom;
    final bytes = files[path];
    if (bytes == null) return response(404, Uint8List(0));
    return response(200, bytes);
  }

  TalkToFitHttpResponse response(
    int status,
    Uint8List bytes, {
    int? contentLength,
    int? cutAt,
  }) {
    final sent = cutAt == null ? bytes : bytes.sublist(0, cutAt);
    return TalkToFitHttpResponse(
      statusCode: status,
      contentLength: contentLength ?? bytes.length,
      body: Stream<List<int>>.fromIterable([
        for (var i = 0; i < sent.length; i += 500)
          sent.sublist(i, i + 500 > sent.length ? sent.length : i + 500),
      ]),
    );
  }

  @override
  void close() {}
}

void main() {
  late Directory root;
  late _FakeHttp http;
  late TalkToFitDownloadService service;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('talktofit_test');
    http = _FakeHttp(_serverFiles());
    service = TalkToFitDownloadService(cacheRoot: root, httpClient: http);
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  List<String> partFiles() => [
    for (final e in root.listSync(recursive: true))
      if (e is File && e.path.endsWith('.part')) e.path,
  ];

  File cached(String path) => File('${service.dataDirectory.path}/$path');

  Future<List<TalkToFitState>> collect(TalkToFitDownload download) =>
      download.states.toList();

  test('downloads the clip, skin, rig and equipment, then is ready', () async {
    final states = await collect(service.open(_id, TalkToFitBody.male));

    expect(states.last, TalkToFitReady(service.dataDirectory.path));
    expect(http.requests, [
      'catalog.json',
      'clips/$_id-male.bin',
      'skins/male.jpg',
      'rigs/body-test-male.json',
      'rigs/body-test-male.bin',
      'equipment/bar-test.json',
      'equipment/bar-test.bin',
      'equipment/bench-test.json',
      'equipment/bench-test.bin',
      'equipment/plate-test.json',
      'equipment/plate-test.bin',
    ]);
    for (final path in http.requests) {
      expect(cached(path).existsSync(), isTrue, reason: path);
    }
    expect(partFiles(), isEmpty);
    expect(service.dataDirectory.path, endsWith('/v2.2.4'));
  });

  test('progress only goes up and ends before ready', () async {
    final states = await collect(service.open(_id, TalkToFitBody.male));

    final progress = [
      for (final s in states.whereType<TalkToFitDownloading>()) s.progress,
    ];
    expect(progress, isNotEmpty);
    expect(progress, orderedEquals([...progress]..sort()));
    expect(progress.every((p) => p >= 0 && p <= 1), isTrue);
    expect(states.last, isA<TalkToFitReady>());
    expect(states.whereType<TalkToFitReady>(), hasLength(1));
  });

  test('cache hit: a complete exercise makes no network call', () async {
    await service.open(_id, TalkToFitBody.male).result;
    expect(http.requests, hasLength(_fileCount));
    http.requests.clear();
    http.intercept = (_) => throw StateError('network must not be used');

    final states = await collect(service.open(_id, TalkToFitBody.male));

    expect(http.requests, isEmpty);
    expect(states, [TalkToFitReady(service.dataDirectory.path)]);
  });

  test(
    'shared files are reused by a second exercise on the same body',
    () async {
      await service.open(_id, TalkToFitBody.male).result;
      http.requests.clear();
      http.files['clips/other-male.bin'] = _clip();

      final result = await service.open('other', TalkToFitBody.male).result;

      expect(result, isA<TalkToFitReady>());
      expect(http.requests, ['clips/other-male.bin']);
    },
  );

  group('partial files are rejected', () {
    test('connection ends early: length differs from Content-Length', () async {
      final clip = http.files['clips/$_id-male.bin']!;
      http.intercept = (path) => path.startsWith('clips/')
          ? http.response(200, clip, cutAt: clip.length - 7)
          : null;

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(result, isA<TalkToFitFailedOpen>());
      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitIncompleteFileException>(),
      );
      expect(cached('clips/$_id-male.bin').existsSync(), isFalse);
      expect(partFiles(), isEmpty);
    });

    test('no Content-Length: the clip layout catches a short file', () async {
      final clip = http.files['clips/$_id-male.bin']!;
      http.intercept = (path) => path.startsWith('clips/')
          ? TalkToFitHttpResponse(
              statusCode: 200,
              body: Stream.value(clip.sublist(0, clip.length - 7)),
            )
          : null;

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitIncompleteFileException>(),
      );
      expect(cached('clips/$_id-male.bin').existsSync(), isFalse);
      expect(partFiles(), isEmpty);
    });

    test('a short rig .bin is checked against the rig layout', () async {
      final bin = http.files['rigs/body-test-male.bin']!;
      http.intercept = (path) => path == 'rigs/body-test-male.bin'
          ? TalkToFitHttpResponse(
              statusCode: 200,
              body: Stream.value(bin.sublist(0, 100)),
            )
          : null;

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitIncompleteFileException>(),
      );
      expect(cached('rigs/body-test-male.bin').existsSync(), isFalse);
      expect(partFiles(), isEmpty);
    });

    test('a truncated file already on disk is fetched again', () async {
      await service.open(_id, TalkToFitBody.male).result;
      final clip = cached('clips/$_id-male.bin');
      await clip.writeAsBytes(
        (await clip.readAsBytes()).sublist(0, 200),
        flush: true,
      );
      http.requests.clear();

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(result, isA<TalkToFitReady>());
      expect(http.requests, ['clips/$_id-male.bin']);
      expect(await clip.length(), http.files['clips/$_id-male.bin']!.length);
    });
  });

  group('errors', () {
    test('offline and not cached gives noConnection', () async {
      http.intercept = (_) => throw const SocketException('Failed host lookup');

      final states = await collect(service.open(_id, TalkToFitBody.male));

      expect(states.last, isA<TalkToFitNoConnection>());
      expect(
        (states.last as TalkToFitNoConnection).error,
        isA<TalkToFitNoConnectionException>(),
      );
      expect(states.any((s) => s is TalkToFitFailedOpen), isFalse);
      expect(partFiles(), isEmpty);
    });

    test(
      'offline with only part of the exercise cached: noConnection',
      () async {
        await service.open(_id, TalkToFitBody.male).result;
        await cached('equipment/plate-test.bin').delete();
        http.intercept = (_) => throw const SocketException('Network is down');

        final result = await service.open(_id, TalkToFitBody.male).result;

        expect(result, isA<TalkToFitNoConnection>());
      },
    );

    test('server error gives failedOpen with the status', () async {
      http.intercept = (path) =>
          path.startsWith('clips/') ? http.response(503, Uint8List(0)) : null;

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(result, isA<TalkToFitFailedOpen>());
      final error = (result as TalkToFitFailedOpen).error;
      expect(error, isA<TalkToFitServerException>());
      expect((error as TalkToFitServerException).statusCode, 503);
    });

    test('unknown exercise (404) gives failedOpen', () async {
      final result = await service
          .open('does-not-exist', TalkToFitBody.male)
          .result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitServerException>(),
      );
    });

    test('unexpected error gives failedOpen(unknown)', () async {
      http.intercept = (_) => throw StateError('boom');

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitUnknownException>(),
      );
    });

    test('a stalled transfer fails instead of hanging', () async {
      final stalled = StreamController<List<int>>();
      addTearDown(stalled.close);
      http.intercept = (path) => path == 'catalog.json'
          ? TalkToFitHttpResponse(statusCode: 200, body: stalled.stream)
          : null;
      service = TalkToFitDownloadService(
        cacheRoot: root,
        httpClient: http,
        idleTimeout: const Duration(milliseconds: 50),
      );

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitUnknownException>(),
      );
      expect(partFiles(), isEmpty);
    });

    test('a rig name that climbs out of the cache is refused', () async {
      http.files['clips/$_id-male.bin'] = _clip(badRig: '../../evil');

      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(
        (result as TalkToFitFailedOpen).error,
        isA<TalkToFitInvalidDataException>(),
      );
      expect(http.requests, isNot(contains(contains('evil'))));
    });

    test(
      'an exercise id with a path in it is refused without a request',
      () async {
        final result = await service
            .open('../secrets', TalkToFitBody.male)
            .result;

        expect(result, isA<TalkToFitFailedOpen>());
        expect(http.requests, isEmpty);
      },
    );

    test('each open retries: a failed open does not block the next', () async {
      var offline = true;
      http.intercept = (_) =>
          offline ? throw const SocketException('offline') : null;

      expect(
        await service.open(_id, TalkToFitBody.male).result,
        isA<TalkToFitNoConnection>(),
      );
      offline = false;
      expect(
        await service.open(_id, TalkToFitBody.male).result,
        isA<TalkToFitReady>(),
      );
    });

    test('no retry loop: a failure makes exactly one request', () async {
      http.intercept = (_) => throw const SocketException('offline');

      await service.open(_id, TalkToFitBody.male).result;
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(http.requests, ['catalog.json']);
    });
  });

  group('cancel', () {
    test('mid-transfer leaves no partial file and no final state', () async {
      final stalled = StreamController<List<int>>();
      var bodyCancelled = false;
      stalled.onCancel = () => bodyCancelled = true;
      http.intercept = (path) => path == 'clips/$_id-male.bin'
          ? TalkToFitHttpResponse(
              statusCode: 200,
              contentLength: 100000,
              body: stalled.stream,
            )
          : null;

      final download = service.open(_id, TalkToFitBody.male);
      final states = <TalkToFitState>[];
      final done = download.states.forEach(states.add);

      // Let the catalog finish and the clip start writing its first bytes.
      while (http.requests.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      stalled.add(List.filled(2000, 1));
      while (partFiles().isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await download.cancel();
      await done;

      expect(partFiles(), isEmpty);
      expect(cached('clips/$_id-male.bin').existsSync(), isFalse);
      expect(bodyCancelled, isTrue);
      expect(await download.result, isNull);
      expect(states.any((s) => s is! TalkToFitDownloading), isFalse);
      // The finished catalog stays: it is complete and shared.
      expect(cached('catalog.json').existsSync(), isTrue);
      expect(http.requests, ['catalog.json', 'clips/$_id-male.bin']);
    });

    test('while waiting for the response leaves nothing behind', () async {
      final response = Completer<TalkToFitHttpResponse>();
      http.intercept = (path) =>
          path == 'catalog.json' ? response.future : null;

      final download = service.open(_id, TalkToFitBody.male);
      final done = download.states.toList();
      while (http.requests.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await download.cancel();
      expect(await done, everyElement(isA<TalkToFitDownloading>()));
      // A response that shows up late is aborted, not written.
      var lateBodyCancelled = false;
      final straggler = StreamController<List<int>>();
      straggler.onCancel = () => lateBodyCancelled = true;
      response.complete(
        TalkToFitHttpResponse(statusCode: 200, body: straggler.stream),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(lateBodyCancelled, isTrue);
      expect(partFiles(), isEmpty);
      expect(cached('catalog.json').existsSync(), isFalse);
      expect(http.requests, ['catalog.json']);
    });

    test('after completion is harmless', () async {
      final download = service.open(_id, TalkToFitBody.male);
      expect(await download.result, isA<TalkToFitReady>());

      await download.cancel();

      expect(cached('catalog.json').existsSync(), isTrue);
    });

    test('reopening after a cancel downloads again', () async {
      final stalled = StreamController<List<int>>();
      http.intercept = (path) => path == 'clips/$_id-male.bin'
          ? TalkToFitHttpResponse(statusCode: 200, body: stalled.stream)
          : null;
      final first = service.open(_id, TalkToFitBody.male);
      final done = first.states.drain<void>();
      while (http.requests.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await first.cancel();
      await done;

      http.intercept = null;
      final result = await service.open(_id, TalkToFitBody.male).result;

      expect(result, isA<TalkToFitReady>());
      expect(partFiles(), isEmpty);
    });
  });

  test(
    'stale .part files from a killed app are swept on the next open',
    () async {
      await service.dataDirectory.create(recursive: true);
      final stale = File('${service.dataDirectory.path}/catalog.json.0.part');
      await stale.writeAsBytes([1, 2, 3]);

      await service.open(_id, TalkToFitBody.male).result;

      expect(stale.existsSync(), isFalse);
    },
  );
}
