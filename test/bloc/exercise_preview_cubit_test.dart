import 'package:fitsanny/bloc/exercise_preview/exercise_preview_cubit.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_talktofit_download.dart';

const _exercise = CatalogExercise(
  id: 'pull-up',
  name: 'Pull-up',
  muscles: [CatalogMuscle(name: 'Lats', share: 1.0)],
  mistakes: [
    CatalogMistake(id: 'kip', label: 'Kipping', region: 'legs'),
    CatalogMistake(id: 'half', label: 'Half reps', region: 'arms'),
  ],
  frames: 90,
  fps: 30,
  set: 'a_pull',
);

const _failure = TalkToFitFailedOpen(TalkToFitInvalidDataException('broken'));
const _offline = TalkToFitNoConnection(TalkToFitNoConnectionException('off'));

void main() {
  late FakeDownloadService downloads;
  late ExercisePreviewCubit cubit;

  ExercisePreviewCubit create({bool startPaused = false}) =>
      ExercisePreviewCubit(
        exercise: _exercise,
        body: TalkToFitBody.female,
        open: downloads.service.open,
        startPaused: startPaused,
        progressDelay: const Duration(milliseconds: 40),
      );

  setUp(() {
    downloads = FakeDownloadService();
  });

  tearDown(() async {
    await cubit.close();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  test('starts opening at once on the chosen body', () {
    cubit = create();

    expect(downloads.downloads, hasLength(1));
    expect(downloads.last.exerciseId, 'pull-up');
    expect(downloads.last.body, TalkToFitBody.female);
    expect(cubit.state.status, PreviewStatus.loading);
    expect(cubit.state.playing, isTrue);
  });

  test('the progress only shows for a download that takes longer', () async {
    cubit = create();

    downloads.last.emit(const TalkToFitDownloading(0.4));
    await settle();
    expect(cubit.state.progress, 0.4);
    expect(cubit.state.showProgress, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(cubit.state.showProgress, isTrue);

    downloads.last.emit(const TalkToFitReady('/data'));
    await settle();
    expect(cubit.state.status, PreviewStatus.ready);
    expect(cubit.state.dataDirectory, '/data');
    expect(cubit.state.showProgress, isFalse);
  });

  test('a cached exercise is ready before the progress would show', () async {
    cubit = create();

    downloads.last.emit(const TalkToFitReady('/data'));
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(cubit.state.showProgress, isFalse);
  });

  test('opens paused when asked to', () {
    cubit = create(startPaused: true);

    expect(cubit.state.playing, isFalse);
  });

  test('every failure is a new attempt, so the view shows each one', () async {
    cubit = create();
    final attempts = <(PreviewStatus, int)>[];
    final subscription = cubit.stream.listen(
      (state) => attempts.add((state.status, state.attempt)),
    );

    downloads.last.emit(_failure);
    await settle();
    cubit.retry();
    downloads.last.emit(_failure);
    await settle();
    cubit.retry();
    downloads.last.emit(_offline);
    await settle();
    await subscription.cancel();

    expect(downloads.downloads, hasLength(3));
    expect(attempts, [
      (PreviewStatus.failed, 1),
      (PreviewStatus.loading, 2),
      (PreviewStatus.failed, 2),
      (PreviewStatus.loading, 3),
      (PreviewStatus.noConnection, 3),
    ]);
  });

  test('retry does nothing while the exercise is still opening', () {
    cubit = create();

    cubit.retry();

    expect(downloads.downloads, hasLength(1));
  });

  test('closing cancels the download', () async {
    cubit = create();
    final download = downloads.last;

    await cubit.close();

    expect(download.cancelled, isTrue);
  });

  test('the form defaults to the first mistake and speed is kept', () async {
    cubit = create();
    downloads.last.emit(const TalkToFitReady('/data'));
    await settle();

    cubit.setForm(PreviewForm.mistake);
    expect(cubit.state.mistakeId, 'kip');
    cubit.selectMistake('half');
    cubit.setForm(PreviewForm.good);
    cubit.setForm(PreviewForm.mistake);
    expect(cubit.state.mistakeId, 'half');
    cubit.selectMistake('unknown');
    expect(cubit.state.mistakeId, 'half');
    cubit.setSpeed(0.5);
    expect(cubit.state.speed, 0.5);
  });
}
