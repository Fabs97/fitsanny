import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Which body the TalktoFit player draws.
enum TalktoFitSex { male, female }

/// Name of the platform view registered in `TalktoFitPlayer.kt`.
const talktoFitPlayerViewType = 'talktofit/player-view';

/// Name of the method channel shared by all player views. Every call carries the `viewId`.
const talktoFitPlayerChannelName = 'talktofit/player';

const _channel = MethodChannel(talktoFitPlayerChannelName);

/// Events the native player sends back for one view.
class TalktoFitPlayerListener {
  const TalktoFitPlayerListener({this.onReady, this.onError, this.onMuscle});

  final VoidCallback? onReady;
  final ValueChanged<String>? onError;

  /// 1 is the first muscle of the exercise, 0 is none.
  final ValueChanged<int>? onMuscle;
}

final _listeners = <int, TalktoFitPlayerListener>{};
var _handlerInstalled = false;

Future<dynamic> _onNativeCall(MethodCall call) async {
  final args = call.arguments as Map?;
  final listener = _listeners[args?['viewId']];
  final value = args?['value'];
  switch (call.method) {
    case 'ready':
      listener?.onReady?.call();
    case 'error':
      listener?.onError?.call('$value');
    case 'muscle':
      if (value is int) listener?.onMuscle?.call(value);
  }
}

/// The Dart end of the `talktofit/player` channel for one platform view.
class TalktoFitPlayerController {
  TalktoFitPlayerController(
    this.viewId, {
    TalktoFitPlayerListener listener = const TalktoFitPlayerListener(),
  }) {
    if (!_handlerInstalled) {
      _channel.setMethodCallHandler(_onNativeCall);
      _handlerInstalled = true;
    }
    _listeners[viewId] = listener;
  }

  final int viewId;

  Future<void> load(String exerciseId, TalktoFitSex sex) =>
      _call('load', {'exerciseId': exerciseId, 'sex': sex.name});

  Future<void> setSpeed(double speed) => _call('setSpeed', {'speed': speed});

  /// Plays or pauses the loop. The player plays after a load.
  Future<void> setPlaying(bool playing) =>
      _call('setPlaying', {'playing': playing});

  /// 1 is the first muscle of the exercise. Null shows all muscles.
  Future<void> selectMuscle(int? muscle) =>
      _call('selectMuscle', {'muscle': muscle});

  /// Shows a mistake of the loaded exercise by its catalog id, or the whole
  /// body with null. With [wrong] false it shows the good form at that place.
  Future<void> setMistake(String? mistakeId, {bool wrong = true}) =>
      _call('setMistake', {'mistakeId': mistakeId, 'wrong': wrong});

  /// Releases the native view state. The controller must not be used after.
  Future<void> dispose() {
    _listeners.remove(viewId);
    return _call('dispose');
  }

  Future<void> _call(String method, [Map<String, Object?> args = const {}]) =>
      _channel.invokeMethod<void>(method, {'viewId': viewId, ...args});
}

/// The TalktoFit 3D exercise player. Android only; elsewhere it shows [fallback].
///
/// [dataDir] is the folder with `catalog.json` and the clip, rig, skin and
/// equipment files of the exercise. The app does not bundle them.
class TalktoFitPlayer extends StatefulWidget {
  const TalktoFitPlayer({
    super.key,
    required this.dataDir,
    required this.exerciseId,
    this.sex = TalktoFitSex.male,
    this.speed = 1,
    this.playing = true,
    this.muscle,
    this.mistakeId,
    this.showWrongForm = true,
    this.onReady,
    this.onError,
    this.onMuscle,
    this.fallback = const SizedBox.shrink(),
  });

  final String dataDir;
  final String exerciseId;
  final TalktoFitSex sex;
  final double speed;

  /// False pauses the loop. It plays by default.
  final bool playing;

  /// 1 is the first muscle of the exercise. Null shows all muscles.
  final int? muscle;
  final String? mistakeId;
  final bool showWrongForm;
  final VoidCallback? onReady;
  final ValueChanged<String>? onError;

  /// A tap on the body in the player.
  final ValueChanged<int>? onMuscle;
  final Widget fallback;

  @override
  State<TalktoFitPlayer> createState() => _TalktoFitPlayerState();
}

class _TalktoFitPlayerState extends State<TalktoFitPlayer> {
  TalktoFitPlayerController? _controller;

  bool get _supported => defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    if (!_supported) return widget.fallback;
    return AndroidView(
      viewType: talktoFitPlayerViewType,
      creationParams: {'dataDir': widget.dataDir},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onCreated,
    );
  }

  void _onCreated(int viewId) {
    final controller = TalktoFitPlayerController(
      viewId,
      listener: TalktoFitPlayerListener(
        onReady: _onReady,
        onError: (message) => widget.onError?.call(message),
        onMuscle: (muscle) => widget.onMuscle?.call(muscle),
      ),
    );
    _controller = controller;
    _load();
    controller.setSpeed(widget.speed).catchError(_report);
  }

  /// Loading resets the muscle and the comparison in the player, so they are
  /// sent again once the exercise is on screen.
  void _onReady() {
    final controller = _controller;
    if (controller == null) return;
    controller.selectMuscle(widget.muscle).catchError(_report);
    controller
        .setMistake(widget.mistakeId, wrong: widget.showWrongForm)
        .catchError(_report);
    if (!widget.playing) controller.setPlaying(false).catchError(_report);
    widget.onReady?.call();
  }

  void _load() {
    _controller
        ?.load(widget.exerciseId, widget.sex)
        .catchError((Object error) => _report(error));
  }

  void _report(Object error) {
    widget.onError?.call(error is PlatformException ? error.code : '$error');
  }

  @override
  void didUpdateWidget(TalktoFitPlayer old) {
    super.didUpdateWidget(old);
    final controller = _controller;
    if (controller == null) return;
    if (old.exerciseId != widget.exerciseId || old.sex != widget.sex) {
      _load();
      return;
    }
    if (old.speed != widget.speed) {
      controller.setSpeed(widget.speed).catchError(_report);
    }
    if (old.playing != widget.playing) {
      controller.setPlaying(widget.playing).catchError(_report);
    }
    if (old.muscle != widget.muscle) {
      controller.selectMuscle(widget.muscle).catchError(_report);
    }
    if (old.mistakeId != widget.mistakeId ||
        old.showWrongForm != widget.showWrongForm) {
      controller
          .setMistake(widget.mistakeId, wrong: widget.showWrongForm)
          .catchError(_report);
    }
  }

  @override
  void dispose() {
    unawaited(_controller?.dispose().catchError((_) {}));
    _controller = null;
    super.dispose();
  }
}
