import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:fitsanny/utils/muscle_labels.dart';
import 'package:flutter/material.dart';

/// One row of the exercise picker. Tap chooses. Library rows can also carry a
/// preview button, which opens the 3D exercise view.
class ExercisePickerRow extends StatelessWidget {
  const ExercisePickerRow({
    super.key,
    required this.item,
    required this.onTap,
    this.onPreview,
    this.trailing,
  });

  final PickerItem item;
  final VoidCallback onTap;

  /// Shown on library rows only: custom and archived exercises have no
  /// animation.
  final VoidCallback? onPreview;

  /// Shown instead of the preview button when given.
  final Widget? trailing;

  String? _subtitle(AppLocalizations l10n) {
    switch (item.kind) {
      case PickerItemKind.library:
        final muscle = item.catalog?.primaryMuscle;
        return muscle == null ? null : muscleLabel(l10n, muscle.name);
      case PickerItemKind.custom:
        return l10n.yourExercise;
      case PickerItemKind.archived:
        return item.usedLogCount == 0
            ? l10n.archivedUnused
            : l10n.archivedUsedLogs(item.usedLogCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final subtitle = _subtitle(l10n);
    final preview = onPreview;
    return ListTile(
      minTileHeight: 64,
      title: Text(item.name),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing:
          trailing ??
          (preview != null && item.kind == PickerItemKind.library
              ? _PreviewButton(
                  tooltip: l10n.pickerPreviewTooltip(item.name),
                  onPressed: preview,
                )
              : null),
      onTap: onTap,
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: const Icon(Icons.view_in_ar_outlined),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerLow,
        foregroundColor: colors.primary,
        fixedSize: const Size(48, 48),
      ),
    );
  }
}

/// The "Archived" title that starts the last group of the picker.
class PickerArchivedHeader extends StatelessWidget {
  const PickerArchivedHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Semantics(
        header: true,
        child: Text(
          l10n.archivedGroup,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// [ExercisePickerRow]s for [items], with the Archived title before the first
/// archived one. [items] come sorted, archived last.
List<Widget> pickerRows(
  List<PickerItem> items, {
  required ValueChanged<PickerItem> onTap,
  ValueChanged<PickerItem>? onPreview,
  Widget? Function(PickerItem item)? trailing,
}) {
  final rows = <Widget>[];
  var archivedStarted = false;
  for (final item in items) {
    if (item.kind == PickerItemKind.archived && !archivedStarted) {
      archivedStarted = true;
      rows.add(const PickerArchivedHeader());
    }
    rows.add(
      ExercisePickerRow(
        key: ValueKey(
          item.exerciseName?.id == null
              ? 'library-${item.catalog?.id}'
              : 'name-${item.exerciseName!.id}',
        ),
        item: item,
        onTap: () => onTap(item),
        onPreview: onPreview == null ? null : () => onPreview(item),
        trailing: trailing?.call(item),
      ),
    );
  }
  return rows;
}
