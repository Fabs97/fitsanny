import 'package:fitsanny/l10n/app_localizations.dart';

/// The translated name of a muscle from the bundled list. Unknown names are
/// shown as they are.
String muscleLabel(AppLocalizations l10n, String name) => switch (name) {
  'Abductors' => l10n.muscleAbductors,
  'Adductors' => l10n.muscleAdductors,
  'Biceps' => l10n.muscleBiceps,
  'Calves' => l10n.muscleCalves,
  'Chest' => l10n.muscleChest,
  'Core' => l10n.muscleCore,
  'Forearms' => l10n.muscleForearms,
  'Front Delts' => l10n.muscleFrontDelts,
  'Glutes' => l10n.muscleGlutes,
  'Hamstrings' => l10n.muscleHamstrings,
  'Hip Flexors' => l10n.muscleHipFlexors,
  'Lats' => l10n.muscleLats,
  'Lower Back' => l10n.muscleLowerBack,
  'Neck' => l10n.muscleNeck,
  'Obliques' => l10n.muscleObliques,
  'Quads' => l10n.muscleQuads,
  'Rear Delts' => l10n.muscleRearDelts,
  'Side Delts' => l10n.muscleSideDelts,
  'Tibialis' => l10n.muscleTibialis,
  'Traps' => l10n.muscleTraps,
  'Triceps' => l10n.muscleTriceps,
  'Upper Back' => l10n.muscleUpperBack,
  _ => name,
};
