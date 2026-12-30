// SPIKE (throwaway, do not merge): shows the upstream TalktoFit ExercisePlayerView (v2.2.4)
// in a Flutter AndroidView. Run with: flutter run -t lib/main_spike.dart
// Add --dart-define=AUTORUN=1 to download, open and cycle every switch by itself.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _tag = 'TalkSpike';
const _autorun = bool.fromEnvironment('AUTORUN');
const _paused = bool.fromEnvironment('PAUSED');
const _exerciseId = String.fromEnvironment(
  'EXERCISE',
  defaultValue: 'barbell-squat',
);
const _base =
    'https://raw.githubusercontent.com/cihataykas/talktofit-3d-exercises/v2.2.4/data';

/// Files one exercise needs for both bodies (computed from the clip headers, see the spike note).
const _files = <String>[
  'catalog.json',
  'clips/barbell-squat-male.bin',
  'clips/barbell-squat-female.bin',
  'skins/male.jpg',
  'skins/female.jpg',
  'rigs/body-grip-male.json',
  'rigs/body-grip-male.bin',
  'rigs/body-grip-female.json',
  'rigs/body-grip-female.bin',
  'equipment/bar-heavy.json',
  'equipment/bar-heavy.bin',
];

void log(String message) => debugPrint('$_tag $message');

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TalktoFit spike',
    theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    home: const TalkToFitSpikePage(),
  );
}

class TalkToFitSpikePage extends StatefulWidget {
  const TalkToFitSpikePage({super.key});

  @override
  State<TalkToFitSpikePage> createState() => _TalkToFitSpikePageState();
}

class _TalkToFitSpikePageState extends State<TalkToFitSpikePage> {
  static const _global = MethodChannel('fitsanny/talktofit');

  int _sdk = 0;
  bool _supported = false;
  String _dir = '';
  String _status = 'starting';
  bool _downloaded = false;
  MethodChannel? _view;
  Map<dynamic, dynamic>? _info;

  String _sex = 'MALE';
  double _speed = 1;
  bool _playing = true;
  int _muscle = 0;
  int _mistake = -1;
  bool _wrong = true;
  double? _fps;
  Stopwatch? _pageClock;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _sdk = await _global.invokeMethod<int>('sdkInt') ?? 0;
    _supported = await _global.invokeMethod<bool>('supported') ?? false;
    _dir = await _global.invokeMethod<String>('dataDir') ?? '';
    log('sdk=$_sdk supported=$_supported dir=$_dir');
    _downloaded = _files.every((f) => File('$_dir/$f').existsSync());
    _set(_supported ? 'ready, data on disk: $_downloaded' : 'unsupported');
    if (_autorun && _supported) {
      if (!_downloaded) await _download();
      _pageClock = Stopwatch()..start();
      setState(() => _downloaded = true);
    }
  }

  void _set(String s) {
    log(s);
    if (mounted) setState(() => _status = s);
  }

  Future<void> _download() async {
    final total = Stopwatch()..start();
    var bytes = 0;
    final client = HttpClient();
    try {
      for (final f in _files) {
        final t = Stopwatch()..start();
        final request = await client.getUrl(Uri.parse('$_base/$f'));
        final response = await request.close();
        if (response.statusCode != 200) {
          throw HttpException('$f -> ${response.statusCode}');
        }
        final file = File('$_dir/$f')..createSync(recursive: true);
        final sink = file.openWrite();
        await response.forEach((chunk) {
          bytes += chunk.length;
          sink.add(chunk);
        });
        await sink.close();
        log(
          'downloaded $f ${file.lengthSync()} B in ${t.elapsedMilliseconds} ms',
        );
      }
      _set(
        'downloaded ${_files.length} files, $bytes B in ${total.elapsedMilliseconds} ms',
      );
      setState(() => _downloaded = true);
    } catch (e) {
      _set('download failed: $e');
    } finally {
      client.close();
    }
  }

  Future<void> _wipe() async {
    final d = Directory(_dir);
    if (d.existsSync()) {
      for (final e in d.listSync()) {
        e.deleteSync(recursive: true);
      }
    }
    setState(() {
      _downloaded = false;
      _view = null;
      _info = null;
    });
    _set('data wiped');
  }

  void _created(int id) {
    final ch = MethodChannel('fitsanny/talktofit-player/$id');
    ch.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'ready':
          final a = call.arguments as Map;
          _set(
            'first frame: ${a['sinceLoadMs']} ms after load(), ${a['sinceCreateMs']} ms after view creation, '
            '${_pageClock?.elapsedMilliseconds} ms after page start',
          );
        case 'fps':
          if (mounted) setState(() => _fps = call.arguments as double);
          log('fps ${call.arguments}');
        case 'error':
          _set('player error: ${call.arguments}');
        case 'muscle':
          setState(() => _muscle = call.arguments as int);
      }
    });
    _view = ch;
    unawaited(_open(ch));
  }

  Future<void> _open(MethodChannel ch) async {
    final t = Stopwatch()..start();
    try {
      final info = await ch.invokeMethod<Map>('open', {
        'dir': _dir,
        'id': _exerciseId,
        'sex': _sex,
      });
      log(
        'open() returned after ${t.elapsedMilliseconds} ms, catalog parse ${info?['catalogParseMs']} ms, '
        '${info?['catalogSize']} exercises',
      );
      setState(() => _info = info);
      if (_autorun) unawaited(_script());
    } catch (e) {
      _set('open failed: $e');
    }
  }

  Future<void> _call(String m, [Object? args]) => _view!.invokeMethod(m, args);

  Future<void> _setSex(String s) async {
    setState(() => _sex = s);
    await _call('sex', {'id': _exerciseId, 'sex': s});
  }

  Future<void> _setSpeed(double v) async {
    setState(() => _speed = v);
    await _call('speed', v);
  }

  Future<void> _setMuscle(int i) async {
    setState(() => _muscle = i);
    await _call('muscle', i);
  }

  Future<void> _setMistake(int i, bool wrong) async {
    setState(() {
      _mistake = i;
      _wrong = wrong;
    });
    await _call('mistake', {'id': _exerciseId, 'index': i, 'wrong': wrong});
  }

  Future<void> _script() async {
    Future<void> step(String name, Future<void> Function() f) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      log('STEP $name');
      await f();
      // Let the camera and blend animations settle, then read the GL surface twice.
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      await _call('snapshot', name);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await _call('snapshot', '$name-b');
    }

    await step('baseline-male-1x', () async {});
    await step('speed-0.25', () => _setSpeed(0.25));
    await step('speed-1', () => _setSpeed(1));
    await step('freeze', () async {
      if (_paused) {
        // Frozen frame, so each switch below can be compared pixel by pixel.
        setState(() => _playing = false);
        await _call('playing', false);
      }
    });
    await step('muscle-1', () => _setMuscle(1));
    await step('muscle-0', () => _setMuscle(0));
    await step('mistake-0-wrong', () => _setMistake(0, true));
    await step('mistake-0-right', () => _setMistake(0, false));
    await step('mistake-none', () => _setMistake(-1, true));
    await step('sex-female', () => _setSex('FEMALE'));
    await step('female-baseline', () async {});
    await step('pause', () => _call('playing', false));
    await step('play', () => _call('playing', true));
    await step('done', () async {});
    log('SCRIPT DONE');
  }

  @override
  Widget build(BuildContext context) {
    final muscles = (_info?['muscles'] as List?)?.cast<String>() ?? const [];
    final mistakes = (_info?['mistakes'] as List?)?.cast<String>() ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('TalktoFit spike (Android)')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'API $_sdk | $_status${_fps == null ? '' : ' | ${_fps!.toStringAsFixed(1)} frames/s'}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            if (!_supported)
              const Expanded(
                child: Center(
                  child: Text('3D exercises need Android 12 (API 31)'),
                ),
              )
            else if (!_downloaded)
              Expanded(
                child: Center(
                  child: FilledButton(
                    onPressed: _download,
                    child: const Text('Download barbell-squat (v2.2.4)'),
                  ),
                ),
              )
            else ...[
              Expanded(
                child: AndroidView(
                  viewType: 'fitsanny/talktofit-player',
                  onPlatformViewCreated: _created,
                ),
              ),
              if (_info != null)
                ConstrainedBox(
                  // Controls scroll in the bottom 30% so the player keeps most of the screen.
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.3,
                  ),
                  child: SingleChildScrollView(
                    child: _controls(muscles, mistakes),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _controls(List<String> muscles, List<String> mistakes) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            children: [
              for (final s in ['MALE', 'FEMALE'])
                ChoiceChip(
                  label: Text(s.toLowerCase()),
                  selected: _sex == s,
                  onSelected: (_) => _setSex(s),
                ),
              for (final v in [0.25, 0.5, 1.0, 2.0])
                ChoiceChip(
                  label: Text('${v}x'),
                  selected: _speed == v,
                  onSelected: (_) => _setSpeed(v),
                ),
              IconButton(
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                onPressed: () {
                  setState(() => _playing = !_playing);
                  _call('playing', _playing);
                },
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('all muscles'),
                selected: _muscle == 0,
                onSelected: (_) => _setMuscle(0),
              ),
              for (var i = 0; i < muscles.length; i++)
                ChoiceChip(
                  label: Text(muscles[i]),
                  selected: _muscle == i + 1,
                  onSelected: (_) => _setMuscle(i + 1),
                ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('no mistake'),
                selected: _mistake == -1,
                onSelected: (_) => _setMistake(-1, true),
              ),
              for (var i = 0; i < mistakes.length; i++)
                ChoiceChip(
                  label: Text(mistakes[i]),
                  selected: _mistake == i,
                  onSelected: (_) => _setMistake(i, _wrong),
                ),
              FilterChip(
                label: const Text('show wrong'),
                selected: _wrong,
                onSelected: (v) => _setMistake(_mistake, v),
              ),
            ],
          ),
          TextButton(
            onPressed: _wipe,
            child: const Text('wipe downloaded data'),
          ),
        ],
      ),
    );
  }
}
