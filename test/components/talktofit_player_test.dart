import 'package:fitsanny/components/talktofit_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(talktoFitPlayerChannelName);
  late List<MethodCall> calls;
  late Object? Function(MethodCall call) reply;

  setUp(() {
    calls = [];
    reply = (_) => null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  // The native side calls the same channel to report events.
  Future<void> fromNative(String method, Object? arguments) async {
    await messenger.handlePlatformMessage(
      talktoFitPlayerChannelName,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall(method, arguments),
      ),
      (_) {},
    );
  }

  group('TalktoFitPlayerController channel contract', () {
    test('sends each method on talktofit/player with its viewId', () async {
      final controller = TalktoFitPlayerController(7);

      await controller.load('barbell-squat', TalktoFitSex.female);
      await controller.setSpeed(0.5);
      await controller.selectMuscle(2);
      await controller.selectMuscle(null);
      await controller.setMistake('flare');
      await controller.setMistake('flare', wrong: false);
      await controller.setMistake(null);
      await controller.dispose();

      expect(calls.map((c) => c.method), [
        'load',
        'setSpeed',
        'selectMuscle',
        'selectMuscle',
        'setMistake',
        'setMistake',
        'setMistake',
        'dispose',
      ]);
      expect(calls.map((c) => c.arguments), [
        {'viewId': 7, 'exerciseId': 'barbell-squat', 'sex': 'female'},
        {'viewId': 7, 'speed': 0.5},
        {'viewId': 7, 'muscle': 2},
        {'viewId': 7, 'muscle': null},
        {'viewId': 7, 'mistakeId': 'flare', 'wrong': true},
        {'viewId': 7, 'mistakeId': 'flare', 'wrong': false},
        {'viewId': 7, 'mistakeId': null, 'wrong': true},
        {'viewId': 7},
      ]);
    });

    test('setPlaying pauses and resumes the loop', () async {
      final controller = TalktoFitPlayerController(8);

      await controller.setPlaying(false);
      await controller.setPlaying(true);

      expect(calls.map((c) => c.method), ['setPlaying', 'setPlaying']);
      expect(calls.map((c) => c.arguments), [
        {'viewId': 8, 'playing': false},
        {'viewId': 8, 'playing': true},
      ]);
    });

    test('a native error reaches the caller as a PlatformException', () async {
      reply = (call) =>
          throw PlatformException(code: 'unknown_exercise', message: 'x');
      final controller = TalktoFitPlayerController(1);

      await expectLater(
        controller.load('nope', TalktoFitSex.male),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            'unknown_exercise',
          ),
        ),
      );
    });

    test('routes native events to the listener of that view only', () async {
      final events = <String>[];
      final controller = TalktoFitPlayerController(
        3,
        listener: TalktoFitPlayerListener(
          onReady: () => events.add('ready'),
          onError: (message) => events.add('error:$message'),
          onMuscle: (muscle) => events.add('muscle:$muscle'),
        ),
      );
      final other = TalktoFitPlayerController(
        4,
        listener: TalktoFitPlayerListener(onReady: () => events.add('other')),
      );

      await fromNative('ready', {'viewId': 3, 'value': null});
      await fromNative('muscle', {'viewId': 3, 'value': 1});
      await fromNative('error', {'viewId': 3, 'value': 'boom'});
      await fromNative('ready', {'viewId': 99, 'value': null});
      await controller.dispose();
      await fromNative('ready', {'viewId': 3, 'value': null});

      expect(events, ['ready', 'muscle:1', 'error:boom']);
      await other.dispose();
    });
  });

  group('TalktoFitPlayer widget', () {
    testWidgets('shows the fallback outside Android', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await tester.pumpWidget(
        const MaterialApp(
          home: TalktoFitPlayer(
            dataDir: '/data',
            exerciseId: 'barbell-squat',
            fallback: Text('needs Android'),
          ),
        ),
      );

      expect(find.text('needs Android'), findsOneWidget);
      expect(calls, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('creates the view, loads, and forwards property changes', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final created = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async {
          created.add(call);
          return call.method == 'create' ? 0 : null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );
      var ready = 0;

      Widget app({
        String id = 'barbell-squat',
        TalktoFitSex sex = TalktoFitSex.male,
        double speed = 1,
        int? muscle,
        String? mistake,
      }) => MaterialApp(
        home: SizedBox(
          width: 300,
          height: 300,
          child: TalktoFitPlayer(
            dataDir: '/data/talktofit',
            exerciseId: id,
            sex: sex,
            speed: speed,
            muscle: muscle,
            mistakeId: mistake,
            onReady: () => ready++,
          ),
        ),
      );

      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump();

      final create = created.firstWhere((c) => c.method == 'create');
      expect((create.arguments as Map)['viewType'], talktoFitPlayerViewType);
      final viewId = (create.arguments as Map)['id'] as int;
      expect(calls.map((c) => c.method), ['load', 'setSpeed']);
      expect(calls.first.arguments, {
        'viewId': viewId,
        'exerciseId': 'barbell-squat',
        'sex': 'male',
      });

      // After the exercise is on screen, the muscle and mistake are sent again.
      calls.clear();
      await fromNative('ready', {'viewId': viewId, 'value': null});
      expect(ready, 1);
      expect(calls.map((c) => c.method), ['selectMuscle', 'setMistake']);

      calls.clear();
      await tester.pumpWidget(app(speed: 0.5, muscle: 2, mistake: 'flare'));
      expect(calls.map((c) => c.method), [
        'setSpeed',
        'selectMuscle',
        'setMistake',
      ]);

      calls.clear();
      await tester.pumpWidget(
        app(id: 'leg-press', sex: TalktoFitSex.female, speed: 0.5),
      );
      expect(calls.map((c) => c.method), ['load']);
      expect(calls.single.arguments, {
        'viewId': viewId,
        'exerciseId': 'leg-press',
        'sex': 'female',
      });

      calls.clear();
      await tester.pumpWidget(const SizedBox());
      expect(calls.map((c) => c.method), ['dispose']);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('pauses after load when asked, and follows the flag', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async => call.method == 'create' ? 0 : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );

      Widget app({required bool playing}) => MaterialApp(
        home: SizedBox(
          width: 300,
          height: 300,
          child: TalktoFitPlayer(
            dataDir: '/data',
            exerciseId: 'barbell-squat',
            playing: playing,
          ),
        ),
      );

      await tester.pumpWidget(app(playing: false));
      await tester.pump();
      await tester.pump();
      // The player plays after a load, so the pause is sent once it is ready.
      expect(calls.map((c) => c.method), ['load', 'setSpeed']);
      final viewId = calls.first.arguments['viewId'] as int;

      calls.clear();
      await fromNative('ready', {'viewId': viewId, 'value': null});
      expect(calls.map((c) => c.method), [
        'selectMuscle',
        'setMistake',
        'setPlaying',
      ]);
      expect(calls.last.arguments, {'viewId': viewId, 'playing': false});

      calls.clear();
      await tester.pumpWidget(app(playing: true));
      expect(calls.map((c) => c.method), ['setPlaying']);
      expect(calls.single.arguments, {'viewId': viewId, 'playing': true});
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
