import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'exercise_preview_state.dart';

/// Starts opening an exercise. The download service's `open` fits.
typedef OpenExercise =
    TalkToFitDownload Function(String exerciseId, TalkToFitBody body);

/// State of one open exercise view: the download, and the settings of the
/// player (play or pause, form, speed). Settings belong to the open view and
/// are not saved.
///
/// The view opens a download at once. Leaving the view closes this cubit,
/// which cancels the download and discards partial files.
class ExercisePreviewCubit extends Cubit<ExercisePreviewState> {
  ExercisePreviewCubit({
    required this.exercise,
    required this.body,
    required OpenExercise open,
    bool startPaused = false,
    this.progressDelay = const Duration(milliseconds: 400),
  }) : _open = open,
       super(ExercisePreviewState(playing: !startPaused)) {
    _start();
  }

  final CatalogExercise exercise;
  final TalkToFitBody body;
  final OpenExercise _open;

  /// The progress strip only shows for a download that takes longer than
  /// this, so a fast one does not flash it.
  final Duration progressDelay;

  TalkToFitDownload? _download;
  StreamSubscription<TalkToFitState>? _subscription;
  Timer? _progressTimer;

  void _start() {
    final attempt = state.attempt + 1;
    emit(
      state.copyWith(
        status: PreviewStatus.loading,
        progress: 0,
        showProgress: false,
        attempt: attempt,
      ),
    );
    _progressTimer?.cancel();
    _progressTimer = Timer(progressDelay, () {
      if (!isClosed && state.status == PreviewStatus.loading) {
        emit(state.copyWith(showProgress: true));
      }
    });

    final download = _open(exercise.id, body);
    _download = download;
    _subscription = download.states.listen((event) {
      if (isClosed || !identical(_download, download)) return;
      switch (event) {
        case TalkToFitDownloading(:final progress):
          emit(state.copyWith(progress: progress));
        case TalkToFitReady(:final dataDirectory):
          _progressTimer?.cancel();
          emit(
            state.copyWith(
              status: PreviewStatus.ready,
              progress: 1,
              showProgress: false,
              dataDirectory: dataDirectory,
            ),
          );
        case TalkToFitFailedOpen():
          _fail(PreviewStatus.failed);
        case TalkToFitNoConnection():
          _fail(PreviewStatus.noConnection);
      }
    });
  }

  void _fail(PreviewStatus status) {
    _progressTimer?.cancel();
    emit(state.copyWith(status: status, showProgress: false));
  }

  /// Opens the exercise again after a failed open. Every failure is shown;
  /// there is no silent retry.
  void retry() {
    if (state.status != PreviewStatus.failed &&
        state.status != PreviewStatus.noConnection) {
      return;
    }
    unawaited(_subscription?.cancel());
    _start();
  }

  /// The player could not show the exercise although its files are there.
  void playerFailed() {
    if (state.status == PreviewStatus.ready) _fail(PreviewStatus.failed);
  }

  void setPlaying(bool playing) => emit(state.copyWith(playing: playing));

  void setSpeed(double speed) => emit(state.copyWith(speed: speed));

  /// Switches between good form and a common mistake. The first mistake is
  /// selected when none was chosen yet.
  void setForm(PreviewForm form) {
    if (form == PreviewForm.mistake && exercise.mistakes.isEmpty) return;
    emit(
      state.copyWith(
        form: form,
        mistakeId: form == PreviewForm.mistake
            ? state.mistakeId ?? exercise.mistakes.first.id
            : state.mistakeId,
      ),
    );
  }

  void selectMistake(String id) {
    if (exercise.mistakes.every((mistake) => mistake.id != id)) return;
    emit(state.copyWith(mistakeId: id));
  }

  @override
  Future<void> close() async {
    // Start cancelling at once, so the transfer stops as the view goes away.
    final cancelling = _download?.cancel();
    _progressTimer?.cancel();
    await _subscription?.cancel();
    await cancelling;
    return super.close();
  }
}
