import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/pages/exercise/exercise_view_page.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_talktofit_download.dart';

const _exercise = CatalogExercise(
  id: 'barbell-bench-press',
  name: 'Barbell Bench Press',
  muscles: [
    CatalogMuscle(name: 'Chest', share: 1.0),
    CatalogMuscle(name: 'Triceps', share: 0.7),
  ],
  mistakes: [
    CatalogMistake(id: 'flare', label: 'Elbows flare out', region: 'arms'),
    CatalogMistake(id: 'arch', label: 'Back arches too much', region: 'back'),
  ],
  frames: 120,
  fps: 30,
  set: 'a_press',
);

void main() {
  late FakeDownloadService downloads;
  late SettingsCubit settings;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    downloads = FakeDownloadService();
    settings = SettingsCubit();
  });

  tearDown(() async {
    await settings.close();
  });

  /// Opens the exercise view on top of a page, as the picker does.
  Future<void> openView(WidgetTester tester) async {
    // A tall phone, so the whole view is on screen.
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<TalkToFitDownloadService>.value(
        value: downloads.service,
        child: BlocProvider<SettingsCubit>.value(
          value: settings,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const ExerciseViewPage(exercise: _exercise),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> emit(WidgetTester tester, TalkToFitState state) async {
    downloads.last.emit(state);
    await tester.pump();
    await tester.pump();
  }

  const failure = TalkToFitFailedOpen(
    TalkToFitInvalidDataException('clips/x.bin is broken'),
  );
  const offline = TalkToFitNoConnection(
    TalkToFitNoConnectionException('no route to host'),
  );

  testWidgets('opens at once on the body from Profile, controls disabled', (
    tester,
  ) async {
    await settings.changePreviewBody(TalkToFitBody.male);
    await openView(tester);

    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(downloads.downloads, hasLength(1));
    expect(downloads.last.exerciseId, 'barbell-bench-press');
    expect(downloads.last.body, TalkToFitBody.male);
    expect(find.text('Body: Male. Change it in Profile.'), findsOneWidget);
    // Nothing to switch the body with in the view.
    expect(find.text('Female'), findsNothing);
    // Form and speed are there but cannot be used while loading.
    final speed = tester.widget<SegmentedButton<double>>(
      find.byType(SegmentedButton<double>),
    );
    expect(speed.onSelectionChanged, isNull);
    expect(find.text('Pause'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('autoplays when ready, and Pause is always in the same place', (
    tester,
  ) async {
    await openView(tester);
    await emit(tester, const TalkToFitReady('/data'));

    expect(find.text('Pause'), findsOneWidget);
    final pause = tester.getCenter(find.text('Pause'));

    await tester.tap(find.text('Pause'));
    await tester.pump();

    expect(find.text('Play'), findsOneWidget);
    expect(tester.getCenter(find.text('Play')), pause);
    final speed = tester.widget<SegmentedButton<double>>(
      find.byType(SegmentedButton<double>),
    );
    expect(speed.onSelectionChanged, isNotNull);
  });

  testWidgets('opens paused when the system asks for reduced motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openView(tester);
    await emit(tester, const TalkToFitReady('/data'));

    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Pause'), findsNothing);
  });

  testWidgets('shows the download progress in the player bar', (tester) async {
    await openView(tester);
    await emit(tester, const TalkToFitDownloading(0.62));
    await tester.pump(const Duration(milliseconds: 401));
    expect(find.text('Downloading… 62%'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.62,
    );
  });

  testWidgets('a failed open shows the dialog again on every failure', (
    tester,
  ) async {
    await openView(tester);

    for (var attempt = 1; attempt <= 3; attempt++) {
      await emit(tester, failure);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget, reason: '#$attempt');
      expect(find.text('Couldn’t load the animation'), findsOneWidget);
      expect(
        find.text('The download didn’t finish. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('No connection'), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      // The dialog is gone and a new attempt started.
      expect(find.byType(AlertDialog), findsNothing);
      expect(downloads.downloads, hasLength(attempt + 1));
    }
    expect(find.byType(ExerciseViewPage), findsOneWidget);
  });

  testWidgets('Close on the error dialog closes the view and the download', (
    tester,
  ) async {
    await openView(tester);
    final download = downloads.last;
    await emit(tester, failure);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pump();

    expect(find.byType(ExerciseViewPage), findsNothing);
    expect(find.text('open'), findsOneWidget);
    expect(download.cancelled, isTrue);
  });

  testWidgets('offline and not cached shows its own No connection dialog', (
    tester,
  ) async {
    await openView(tester);
    await emit(tester, offline);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('No connection'), findsOneWidget);
    expect(
      find.text(
        'Connect to Wi-Fi or mobile data to load this animation. '
        'Animations you have already opened work offline.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.text('Couldn’t load the animation'), findsNothing);

    // Still offline on Retry: the same dialog again.
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(downloads.downloads, hasLength(2));
    await emit(tester, offline);
    await tester.pumpAndSettle();
    expect(find.text('No connection'), findsOneWidget);

    // Back online: no dialog, the player starts.
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await emit(tester, const TalkToFitReady('/data'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets('leaving the view cancels the download', (tester) async {
    await openView(tester);
    final download = downloads.last;
    await emit(tester, const TalkToFitDownloading(0.3));
    expect(download.cancelled, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump();

    expect(find.byType(ExerciseViewPage), findsNothing);
    expect(download.cancelled, isTrue);
  });

  testWidgets('Common mistake lists the mistakes and selects the first', (
    tester,
  ) async {
    await openView(tester);
    await emit(tester, const TalkToFitReady('/data'));
    expect(find.text('Elbows flare out'), findsNothing);

    await tester.tap(find.text('Common mistake'));
    await tester.pump();

    expect(find.text('Which mistake'), findsOneWidget);
    expect(find.text('Elbows flare out'), findsOneWidget);
    expect(find.text('Back arches too much'), findsOneWidget);
    expect(find.text('Common mistake: Elbows flare out'), findsOneWidget);

    await tester.tap(find.text('Back arches too much'));
    await tester.pump();
    expect(find.text('Common mistake: Back arches too much'), findsOneWidget);
  });

  testWidgets('shows muscles, the limits of the animation and no brand name', (
    tester,
  ) async {
    await openView(tester);

    expect(find.text('Main: Chest'), findsOneWidget);
    expect(find.text('Support: Triceps'), findsOneWidget);
    expect(
      find.text(
        'Animation is an approximation; the body may overlap equipment '
        'slightly.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('This is not medical advice.'), findsOneWidget);
    expect(
      find.textContaining(RegExp('talktofit', caseSensitive: false)),
      findsNothing,
    );
  });
}
