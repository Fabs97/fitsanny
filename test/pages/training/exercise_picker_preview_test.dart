import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/exercise_picker/exercise_picker_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/exercise_dropdown.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/model/exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/exercise/exercise_view_page.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_exercise_picker_cubit.dart';
import '../../helpers/fake_talktofit_download.dart';

class _TrainingCubit extends Cubit<TrainingState> implements TrainingCubit {
  _TrainingCubit()
    : super(
        NewTraining(
          training: Training(
            title: 'Push',
            exercises: [Exercise(exerciseNameId: 0, reps: 8, kgs: 20)],
          ),
        ),
      );

  final changes = <(int, int)>[];

  @override
  void changeExerciseInNewTraining(int index, int exerciseNameId) {
    changes.add((index, exerciseNameId));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExerciseNameCubit extends Cubit<ExerciseNamesState>
    implements ExerciseNameCubit {
  _ExerciseNameCubit() : super(const ExerciseNamesLoaded([]));

  @override
  Future<void> loadExerciseNames() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _bench = CatalogExercise(
  id: 'barbell-bench-press',
  name: 'Barbell Bench Press',
  muscles: [CatalogMuscle(name: 'Chest', share: 1.0)],
  mistakes: [],
  frames: 120,
  fps: 30,
  set: 'a_press',
);

void main() {
  late FakeDownloadService downloads;
  late FakeExercisePickerCubit picker;
  late _TrainingCubit training;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    downloads = FakeDownloadService();
    training = _TrainingCubit();
    picker = FakeExercisePickerCubit([
      const PickerItem(
        kind: PickerItemKind.library,
        name: 'Barbell Bench Press',
        catalog: _bench,
      ),
      const PickerItem(
        kind: PickerItemKind.custom,
        name: 'Zercher curl',
        exerciseName: ExerciseName(id: 40, name: 'Zercher curl'),
      ),
      const PickerItem(
        kind: PickerItemKind.archived,
        name: 'Old lift',
        exerciseName: ExerciseName(id: 41, name: 'Old lift', archived: true),
        usedLogCount: 3,
      ),
    ]);
  });

  Future<void> openPicker(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = SettingsCubit();
    addTearDown(settings.close);
    await tester.pumpWidget(
      RepositoryProvider<TalkToFitDownloadService>.value(
        value: downloads.service,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<TrainingCubit>.value(value: training),
            BlocProvider<ExerciseNameCubit>.value(value: _ExerciseNameCubit()),
            BlocProvider<ExercisePickerCubit>.value(value: picker),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => Scaffold(
                    body: FormBuilder(
                      child: const ExerciseDropdown(
                        name: 'exercise',
                        exerciseIndex: 0,
                      ),
                    ),
                  ),
                ),
                GoRoute(
                  path: '/exercise',
                  builder: (context, state) => ExerciseViewPage(
                    exercise: state.extra as CatalogExercise,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SearchBar));
    await tester.pumpAndSettle();
  }

  testWidgets('rows show the muscle, Your exercise, and an Archived group', (
    tester,
  ) async {
    await openPicker(tester);

    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('Zercher curl'), findsOneWidget);
    expect(find.text('Your exercise'), findsOneWidget);
    // The Archived title comes right before the archived rows, at the end.
    expect(
      tester.getTopLeft(find.text('Archived')).dy,
      lessThan(tester.getTopLeft(find.text('Old lift')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Archived')).dy,
      greaterThan(tester.getTopLeft(find.text('Zercher curl')).dy),
    );
    expect(find.text('Used in 3 logs'), findsOneWidget);
    // Only a library row has an animation to preview.
    expect(find.byIcon(Icons.view_in_ar_outlined), findsOneWidget);
    expect(find.byTooltip('Preview Barbell Bench Press in 3D'), findsOneWidget);
    // No download state on rows.
    expect(find.byIcon(Icons.cloud_download_outlined), findsNothing);
    expect(downloads.downloads, isEmpty);
  });

  testWidgets('the preview button opens the exercise view and the download', (
    tester,
  ) async {
    await openPicker(tester);

    await tester.tap(find.byTooltip('Preview Barbell Bench Press in 3D'));
    await tester.pumpAndSettle();

    expect(find.byType(ExerciseViewPage), findsOneWidget);
    expect(downloads.downloads, hasLength(1));
    expect(downloads.last.exerciseId, 'barbell-bench-press');
    // Female is the default body.
    expect(downloads.last.body, TalkToFitBody.female);

    // Back returns to the picker as it was and stops the download.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseViewPage), findsNothing);
    expect(downloads.last.cancelled, isTrue);
    expect(find.text('Zercher curl'), findsOneWidget);
    expect(training.changes, isEmpty);
  });

  testWidgets('tapping a library row stores it and chooses it', (tester) async {
    await openPicker(tester);

    await tester.tap(find.text('Barbell Bench Press'));
    await tester.pumpAndSettle();

    expect(picker.chosen.map((item) => item.name), ['Barbell Bench Press']);
    expect(training.changes, [(0, 1001)]);
    expect(find.byType(ExerciseViewPage), findsNothing);
  });
}
