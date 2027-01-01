part of 'exercise_preview_cubit.dart';

enum PreviewStatus {
  /// Opening: reading the cache or downloading.
  loading,

  /// Every file is on disk and the player can start.
  ready,

  /// The download failed (server, disk, timeout ...).
  failed,

  /// Offline and the exercise is not cached.
  noConnection,
}

enum PreviewForm { good, mistake }

class ExercisePreviewState extends Equatable {
  const ExercisePreviewState({
    this.status = PreviewStatus.loading,
    this.progress = 0,
    this.showProgress = false,
    this.dataDirectory,
    this.attempt = 0,
    this.playing = true,
    this.form = PreviewForm.good,
    this.mistakeId,
    this.speed = 1,
  });

  final PreviewStatus status;

  /// Download progress, 0 to 1.
  final double progress;

  /// True once a download has run longer than the progress delay.
  final bool showProgress;

  /// Folder to point the player at, once [status] is ready.
  final String? dataDirectory;

  /// Counts the open attempts. A repeated failure is a new attempt, so the
  /// view shows its dialog again.
  final int attempt;
  final bool playing;
  final PreviewForm form;

  /// The mistake shown in [PreviewForm.mistake].
  final String? mistakeId;
  final double speed;

  bool get isReady => status == PreviewStatus.ready;

  ExercisePreviewState copyWith({
    PreviewStatus? status,
    double? progress,
    bool? showProgress,
    String? dataDirectory,
    int? attempt,
    bool? playing,
    PreviewForm? form,
    String? mistakeId,
    double? speed,
  }) => ExercisePreviewState(
    status: status ?? this.status,
    progress: progress ?? this.progress,
    showProgress: showProgress ?? this.showProgress,
    dataDirectory: dataDirectory ?? this.dataDirectory,
    attempt: attempt ?? this.attempt,
    playing: playing ?? this.playing,
    form: form ?? this.form,
    mistakeId: mistakeId ?? this.mistakeId,
    speed: speed ?? this.speed,
  );

  @override
  List<Object?> get props => [
    status,
    progress,
    showProgress,
    dataDirectory,
    attempt,
    playing,
    form,
    mistakeId,
    speed,
  ];
}
