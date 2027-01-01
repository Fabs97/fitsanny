import 'package:fitsanny/bloc/exercise_preview/exercise_preview_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/components/open_error_dialog.dart';
import 'package:fitsanny/components/talktofit_player.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:fitsanny/theme.dart';
import 'package:fitsanny/utils/muscle_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The 3D view of one library exercise. Opens from the preview button of a
/// picker row and starts loading at once; leaving it cancels the download.
///
/// The body comes from the Profile setting. Download state shows only here.
class ExerciseViewPage extends StatelessWidget {
  const ExerciseViewPage({super.key, required this.exercise});

  final CatalogExercise exercise;

  @override
  Widget build(BuildContext context) {
    final service = context.read<TalkToFitDownloadService>();
    final body = context.read<SettingsCubit>().state.previewBody;
    // The system asks for less motion: the clip opens paused.
    final startPaused = MediaQuery.disableAnimationsOf(context);
    return BlocProvider(
      create: (context) => ExercisePreviewCubit(
        exercise: exercise,
        body: body,
        open: service.open,
        startPaused: startPaused,
      ),
      child: _ExerciseView(exercise: exercise),
    );
  }
}

class _ExerciseView extends StatelessWidget {
  const _ExerciseView({required this.exercise});

  final CatalogExercise exercise;

  /// Every failed open shows the dialog again. Close leaves the view.
  Future<void> _showError(
    BuildContext context,
    ExercisePreviewState state,
  ) async {
    final cubit = context.read<ExercisePreviewCubit>();
    final retry = await OpenErrorDialog.show(
      context,
      noConnection: state.status == PreviewStatus.noConnection,
    );
    if (!context.mounted) return;
    if (retry) {
      cubit.retry();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocListener<ExercisePreviewCubit, ExercisePreviewState>(
      listenWhen: (previous, current) =>
          (current.status == PreviewStatus.failed ||
              current.status == PreviewStatus.noConnection) &&
          (previous.status != current.status ||
              previous.attempt != current.attempt),
      listener: _showError,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          title: Text(exercise.name, maxLines: 2),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PlayerCard(exercise: exercise),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoText(l10n.infoApprox),
                    const SizedBox(height: AppSpacing.md),
                    _SettingsCard(exercise: exercise),
                    const SizedBox(height: AppSpacing.md),
                    _MusclesCard(exercise: exercise),
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.aboutTitle,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoText(l10n.aboutBody),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoText extends StatelessWidget {
  const _InfoText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// The 3D stage on top and a fixed-height bar below, so nothing moves when
/// the clip becomes ready.
class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.exercise});

  final CatalogExercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Semantics(
              container: true,
              label: l10n.playerStageLabel,
              child: BlocBuilder<ExercisePreviewCubit, ExercisePreviewState>(
                builder: (context, state) => _Stage(
                  exercise: exercise,
                  state: state,
                  body: context.read<ExercisePreviewCubit>().body,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 72,
            child: Center(
              child: BlocBuilder<ExercisePreviewCubit, ExercisePreviewState>(
                builder: (context, state) => _PlayerBar(state: state),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.exercise,
    required this.state,
    required this.body,
  });

  final CatalogExercise exercise;
  final ExercisePreviewState state;
  final TalkToFitBody body;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    const silhouette = _Silhouette();
    final dataDirectory = state.dataDirectory;
    final mistake = state.form == PreviewForm.mistake
        ? exercise.mistakes.where((m) => m.id == state.mistakeId).firstOrNull
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (state.isReady && dataDirectory != null)
          TalktoFitPlayer(
            dataDir: dataDirectory,
            exerciseId: exercise.id,
            sex: body == TalkToFitBody.male
                ? TalktoFitSex.male
                : TalktoFitSex.female,
            speed: state.speed,
            playing: state.playing,
            mistakeId: mistake?.id,
            onError: (_) => context.read<ExercisePreviewCubit>().playerFailed(),
            fallback: silhouette,
          )
        else
          silhouette,
        if (mistake != null && state.isReady)
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.sm,
            child: Text(
              l10n.mistakeStage(mistake.label),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
      ],
    );
  }
}

/// Drawn by the app, shown until the clip is ready. Needs no download.
class _Silhouette extends StatelessWidget {
  const _Silhouette();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: Icon(
          Icons.accessibility_new,
          size: 96,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PlayerBar extends StatelessWidget {
  const _PlayerBar({required this.state});

  final ExercisePreviewState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ExercisePreviewCubit>();
    if (state.isReady) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(132, 48)),
        onPressed: () => cubit.setPlaying(!state.playing),
        icon: Icon(state.playing ? Icons.pause : Icons.play_arrow),
        label: Text(state.playing ? l10n.playerPause : l10n.playerPlay),
      );
    }
    if (state.status == PreviewStatus.loading && state.showProgress) {
      final percent = (state.progress * 100).round();
      final label = l10n.playerDownloading(percent);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: state.progress,
              minHeight: 8,
              semanticsLabel: label,
              semanticsValue: '$percent%',
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Form, mistake and speed. Disabled while the clip loads, so nothing shifts
/// when it arrives. The body is a static line; it is changed in Profile.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.exercise});

  final CatalogExercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ExercisePreviewCubit>();
    final bodyLabel = cubit.body == TalkToFitBody.male
        ? l10n.male
        : l10n.female;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: BlocBuilder<ExercisePreviewCubit, ExercisePreviewState>(
          builder: (context, state) {
            final enabled = state.isReady;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoText(l10n.playerBodyLine(bodyLabel)),
                if (exercise.mistakes.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _Label(l10n.formLabel),
                  SegmentedButton<PreviewForm>(
                    segments: [
                      ButtonSegment(
                        value: PreviewForm.good,
                        label: Text(l10n.formGood),
                      ),
                      ButtonSegment(
                        value: PreviewForm.mistake,
                        label: Text(l10n.formMistake),
                      ),
                    ],
                    selected: {state.form},
                    onSelectionChanged: enabled
                        ? (selection) => cubit.setForm(selection.single)
                        : null,
                  ),
                ],
                if (state.form == PreviewForm.mistake) ...[
                  const SizedBox(height: AppSpacing.md),
                  _Label(l10n.whichMistake),
                  RadioGroup<String>(
                    groupValue: state.mistakeId,
                    onChanged: (id) {
                      if (enabled && id != null) cubit.selectMistake(id);
                    },
                    child: Column(
                      children: [
                        for (final mistake in exercise.mistakes)
                          RadioListTile<String>(
                            value: mistake.id,
                            enabled: enabled,
                            title: Text(mistake.label),
                            contentPadding: EdgeInsets.zero,
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                _Label(l10n.speedLabel),
                SegmentedButton<double>(
                  segments: const [
                    ButtonSegment(value: 0.25, label: Text('0.25×')),
                    ButtonSegment(value: 0.5, label: Text('0.5×')),
                    ButtonSegment(value: 1, label: Text('1×')),
                  ],
                  selected: {state.speed},
                  onSelectionChanged: enabled
                      ? (selection) => cubit.setSpeed(selection.single)
                      : null,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Muscles worked: main ones solid, supporting ones hatched, so colour is not
/// the only cue.
class _MusclesCard extends StatelessWidget {
  const _MusclesCard({required this.exercise});

  final CatalogExercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final muscles = exercise.muscles;
    final top = muscles.fold<double>(
      0,
      (max, muscle) => muscle.share > max ? muscle.share : max,
    );
    final main = [
      for (final muscle in muscles)
        if (muscle.share >= top) muscleLabel(l10n, muscle.name),
    ];
    final support = [
      for (final muscle in muscles)
        if (muscle.share < top) muscleLabel(l10n, muscle.name),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.musclesTitle,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (main.isNotEmpty)
              _LegendRow(
                hatched: false,
                text: '${l10n.muscleMain}: ${main.join(', ')}',
              ),
            if (support.isNotEmpty)
              _LegendRow(
                hatched: true,
                text: '${l10n.muscleSupport}: ${support.join(', ')}',
              ),
            const SizedBox(height: AppSpacing.sm),
            _InfoText(l10n.infoColours),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.hatched, required this.text});

  final bool hatched;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: const Size(20, 20),
              painter: _SwatchPainter(color: color, hatched: hatched),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.color, required this.hatched});

  final Color color;
  final bool hatched;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (!hatched) {
      canvas.drawRect(rect, Paint()..color = color);
      return;
    }
    canvas.save();
    canvas.clipRect(rect);
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = -size.height; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
    canvas.restore();
    canvas.drawRect(rect.deflate(1), outline);
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.color != color || old.hatched != hatched;
}
