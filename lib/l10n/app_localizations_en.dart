// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String homeGreeting(String timeOfDay) {
    return 'Good $timeOfDay, Sanny';
  }

  @override
  String get homeTimeOfDayMorning => 'morning';

  @override
  String get homeTimeOfDayAfternoon => 'afternoon';

  @override
  String get homeTimeOfDayEvening => 'evening';

  @override
  String get homeSubtitle => 'Looks like a great moment for a training';

  @override
  String reps(int count) {
    return '$count reps';
  }

  @override
  String get trainingHistoryTitle => 'Training history';

  @override
  String get noLogsFound => 'Nothing logged in the last 30 days.';

  @override
  String setsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '$count set',
    );
    return '$_temp0';
  }

  @override
  String get dateLabel => 'Date';

  @override
  String get addSetButton => '+ Set';

  @override
  String addSetTo(String exercise) {
    return 'Add set to $exercise';
  }

  @override
  String setAddedTo(int n, String exercise) {
    return 'Set $n added to $exercise';
  }

  @override
  String removeSetN(int n) {
    return 'Remove set $n';
  }

  @override
  String setRemovedFrom(int n, String exercise) {
    return 'Set $n removed from $exercise';
  }

  @override
  String get undoAction => 'Undo';

  @override
  String get kgUnit => 'kg';

  @override
  String get repsUnit => 'reps';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get myGoalsTitle => 'My goals';

  @override
  String get noGoalsSetYet => 'No goals yet';

  @override
  String goalSubtitle(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps reps';
  }

  @override
  String goalSubtitleFreeWeight(int reps) {
    return 'Free weight × $reps reps';
  }

  @override
  String get addGoalTitle => 'Add goal';

  @override
  String get editGoalTitle => 'Edit goal';

  @override
  String get confirmDeleteGoalTitle => 'Delete goal?';

  @override
  String get confirmDeleteGoalMessage =>
      'This goal will be removed. This cannot be undone.';

  @override
  String get exerciseLabel => 'Exercise';

  @override
  String get targetRepsLabel => 'Target reps';

  @override
  String get targetKgsLabel => 'Target weight (kg)';

  @override
  String get loading => 'Loading...';

  @override
  String get updateTrainingTitle => 'Edit training';

  @override
  String get noTrainingsAvailable => 'Add one to start logging your sets.';

  @override
  String get addTraining => 'Add training';

  @override
  String get exerciseNameLabel => 'Exercise name';

  @override
  String get titleLabel => 'Title';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get addExercise => 'Add exercise';

  @override
  String get chooseTrainingHint => 'Choose a training';

  @override
  String setLabel(int count) {
    return 'set $count';
  }

  @override
  String get kgsLabel => 'Weight (kg)';

  @override
  String get repsLabel => 'Reps';

  @override
  String errorPrefix(String message) {
    return 'Error: $message';
  }

  @override
  String get deletedBackupFailed => 'Training deleted, but the backup failed.';

  @override
  String get deleteTrainingTitle => 'Delete training?';

  @override
  String deleteTrainingMessage(String title) {
    return '\"$title\" and its workout history will be permanently deleted. This cannot be undone.';
  }

  @override
  String get exerciseSavedBackupFailed =>
      'Exercise saved, but the backup failed.';

  @override
  String get homeTooltip => 'Home';

  @override
  String get trainingTooltip => 'Training';

  @override
  String get logTooltip => 'Log';

  @override
  String get startLogTooltip => 'Start log';

  @override
  String get goalsTooltip => 'Goals';

  @override
  String get pleaseChooseTraining => 'Choose a training first';

  @override
  String get goalTypeLabel => 'Goal type';

  @override
  String get goalTypeReps => 'Reps';

  @override
  String get goalTypeWeight => 'Weight';

  @override
  String get setsLabel => 'Sets';

  @override
  String get reorderExerciseTooltip => 'Reorder exercise';

  @override
  String get deleteExerciseTitle => 'Delete exercise?';

  @override
  String get deleteExerciseMessage =>
      'This exercise will be removed from the training.';

  @override
  String get calendarTooltip => 'Calendar';

  @override
  String get calendarTitle => 'Performance calendar';

  @override
  String get previousMonthTooltip => 'Previous month';

  @override
  String get nextMonthTooltip => 'Next month';

  @override
  String monthlyWorkouts(int count) {
    return 'Workouts this month: $count';
  }

  @override
  String get volumeChartTitle => 'Daily volume';

  @override
  String totalVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Total volume: $volumeString kg';
  }

  @override
  String dailyVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Selected day volume: $volumeString kg';
  }

  @override
  String get dailyDetails => 'Daily details';

  @override
  String get exerciseProgressDetails => 'Exercise progress details';

  @override
  String get selectExercise => 'Choose an exercise';

  @override
  String startingWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Starting weight: $weightString kg';
  }

  @override
  String latestWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Latest weight: $weightString kg';
  }

  @override
  String weightChange(double change, double percent) {
    final intl.NumberFormat changeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String changeString = changeNumberFormat.format(change);
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String percentString = percentNumberFormat.format(percent);

    return 'Change: $changeString kg ($percentString%)';
  }

  @override
  String get noExerciseHistory => 'No saved performance for this exercise.';

  @override
  String get noExerciseSessionsThisMonth =>
      'No sessions for this exercise this month.';

  @override
  String get noWorkoutsThisMonth => 'No workouts this month.';

  @override
  String get noWorkoutsOnDay => 'No workouts on this day.';

  @override
  String get unknownTraining => 'Workout';

  @override
  String goalProgress(double current, double target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString of $targetString kg';
  }

  @override
  String goalProgressReps(int current, int target) {
    return '$current of $target reps';
  }

  @override
  String weightValue(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return '$weightString kg';
  }

  @override
  String get noLogsTitle => 'No logs yet';

  @override
  String get newLogTooltip => 'New log';

  @override
  String get setColumn => 'Set';

  @override
  String get noGoalsHint => 'Set a target weight or reps for an exercise.';

  @override
  String get noTrainingsTitle => 'No trainings yet';

  @override
  String exercisesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '$count exercise',
    );
    return '$_temp0';
  }

  @override
  String workoutsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '$count workout',
    );
    return '$_temp0';
  }

  @override
  String exerciseNumber(int count) {
    return 'Exercise $count';
  }

  @override
  String get newExerciseTitle => 'New exercise';

  @override
  String get create => 'Create';

  @override
  String get noExercisesFound => 'No exercises found';

  @override
  String get noTrainingsFound => 'No trainings found';

  @override
  String get unknownExercise => 'Unknown exercise';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get titleRequired => 'Enter a title';

  @override
  String get increaseTooltip => 'Increase';

  @override
  String get decreaseTooltip => 'Decrease';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String logSavedBackupFailed(String message) {
    return 'Log saved, but the backup failed: $message';
  }

  @override
  String get deleteGoal => 'Delete goal';

  @override
  String get goalWeightError =>
      'Enter a weight of 0 kg or more. Use 0 kg for free weight.';

  @override
  String get goalRepsError => 'Enter the reps as a whole number.';

  @override
  String get goalProgressLabel => 'Progress';

  @override
  String goalTargetLine(String target) {
    return 'Target: $target';
  }

  @override
  String goalLastLogged(String value, String date) {
    return 'Last logged: $value on $date';
  }

  @override
  String goalLastLoggedNoDate(String value) {
    return 'Last logged: $value';
  }

  @override
  String get goalNotLoggedYet => 'Not logged yet';

  @override
  String get goalNotLoggedHint =>
      'Log this exercise to see your progress here.';

  @override
  String goalDeltaWeightUp(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '+$kgsString kg vs last time';
  }

  @override
  String goalDeltaWeightDown(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '−$kgsString kg vs last time';
  }

  @override
  String get goalDeltaWeightSame => 'Same weight as last time';

  @override
  String goalDeltaRepsUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count reps vs last time',
      one: '+$count rep vs last time',
    );
    return '$_temp0';
  }

  @override
  String goalDeltaRepsDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '−$count reps vs last time',
      one: '−$count rep vs last time',
    );
    return '$_temp0';
  }

  @override
  String get goalDeltaRepsSame => 'Same reps as last time';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileGoalsLabel => 'Goals';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageLabel => 'Language';

  @override
  String get exportData => 'Export data';

  @override
  String get exportDataHint => 'Save a copy of your database';

  @override
  String get exportSaved => 'Database export saved';

  @override
  String get exportFailed => 'Export failed. Please try again.';

  @override
  String get homeUpNext => 'Up next';

  @override
  String homeLastDone(String date) {
    return 'last done $date';
  }

  @override
  String get homeNotDoneYet => 'not done yet';

  @override
  String homeExercisePreview(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more',
      one: '1 more',
    );
    return '$names and $_temp0';
  }

  @override
  String get homeChooseAnotherTraining => 'Choose another training';

  @override
  String get homeSinceLastTime => 'Since last time';

  @override
  String homeVolumeLabel(String training, String date) {
    return 'Volume · $training, $date';
  }

  @override
  String homeHeaviestSetLabel(String exercise) {
    return 'Heaviest set · $exercise';
  }

  @override
  String homeDeltaVsLastTime(String delta) {
    return '$delta kg vs last time';
  }

  @override
  String get homeDeltaSameAsLastTime => 'Same as last time';

  @override
  String get homeGoalsTitle => 'Goals';

  @override
  String get homeSeeAll => 'See all';

  @override
  String homeGoalDeltaKg(String delta) {
    return '$delta kg in 30 days';
  }

  @override
  String homeGoalDeltaReps(String delta) {
    return '$delta reps in 30 days';
  }

  @override
  String get homeGoalDeltaSame => 'Same as 30 days ago';

  @override
  String setsLoggedProgress(int logged, int total) {
    return '$logged of $total sets logged';
  }

  @override
  String get logSet => 'Log set';

  @override
  String setLoggedLabel(int count) {
    return 'Set $count logged';
  }

  @override
  String get markSetNotLogged => 'Mark as not logged';

  @override
  String get searchExercisesHint => 'Search exercises';

  @override
  String get recentExercises => 'Recent';

  @override
  String get allExercises => 'All exercises';

  @override
  String get createExercise => 'Create exercise';

  @override
  String lastTimeReps(int reps, String date) {
    return 'Last time $reps reps · $date';
  }

  @override
  String lastTimeSet(String kgs, int reps, String date) {
    return 'Last time $kgs kg × $reps reps · $date';
  }

  @override
  String logSetN(int n) {
    return 'Log set $n';
  }

  @override
  String updateSetN(int n) {
    return 'Update set $n';
  }

  @override
  String allSetsLogged(int total) {
    return 'All $total sets logged';
  }

  @override
  String get saveLog => 'Save log';

  @override
  String dockSetTitle(String exercise, int index, int total) {
    return '$exercise · set $index of $total';
  }

  @override
  String get discardLogTitle => 'Discard this log?';

  @override
  String discardLogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count logged sets will be lost. Keep logging to continue where you left off.',
      one:
          '$count logged set will be lost. Keep logging to continue where you left off.',
    );
    return '$_temp0';
  }

  @override
  String get keepLogging => 'Keep logging';

  @override
  String get discardLog => 'Discard';

  @override
  String captionAlsoSet(String sets, String what) {
    return 'Also set $sets → $what';
  }

  @override
  String captionAlsoChanged(String sets) {
    return 'Also changed set $sets';
  }

  @override
  String captionWeight(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg';
  }

  @override
  String captionReps(int reps) {
    return '$reps reps';
  }

  @override
  String captionWeightReps(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps';
  }

  @override
  String setsRangeSpoken(int from, int to) {
    return '$from to $to';
  }

  @override
  String announceSetLogged(int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Set $n logged, $kgsString kilograms, $reps reps.';
  }

  @override
  String announceAlsoSet(String sets, String what) {
    return 'Also set $sets now $what.';
  }

  @override
  String announceAlsoChanged(String sets) {
    return 'Also changed set $sets.';
  }

  @override
  String announceNextSet(String exercise, int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Next: $exercise, set $n, $kgsString kilograms, $reps reps.';
  }

  @override
  String get announceAllSetsLogged => 'All sets logged. Save the log.';

  @override
  String pickerPreviewTooltip(String name) {
    return 'Preview $name in 3D';
  }

  @override
  String get archivedGroup => 'Archived';

  @override
  String archivedUsedLogs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used in $count logs',
      one: 'Used in $count log',
    );
    return '$_temp0';
  }

  @override
  String get archivedUnused => 'Not used in any log';

  @override
  String get yourExercise => 'Your exercise';

  @override
  String createNamed(String q) {
    return 'Create “$q”';
  }

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String playerDownloading(int p) {
    return 'Downloading… $p%';
  }

  @override
  String playerBodyLine(String body) {
    return 'Body: $body. Change it in Profile.';
  }

  @override
  String get playerStageLabel => '3D exercise preview';

  @override
  String mistakeStage(String label) {
    return 'Common mistake: $label';
  }

  @override
  String get formLabel => 'Form';

  @override
  String get formGood => 'Good form';

  @override
  String get formMistake => 'Common mistake';

  @override
  String get whichMistake => 'Which mistake';

  @override
  String get speedLabel => 'Speed';

  @override
  String get musclesTitle => 'Muscles';

  @override
  String get muscleMain => 'Main';

  @override
  String get muscleSupport => 'Support';

  @override
  String get infoApprox =>
      'Animation is an approximation; the body may overlap equipment slightly.';

  @override
  String get infoColours =>
      'Colours show which muscles work and roughly how hard, not measured activation.';

  @override
  String get aboutTitle => 'About these animations';

  @override
  String get aboutBody =>
      'Movements are calculated from key poses, not recorded, and the body model has no toe joint. Fast lifts can look soft. This is not medical advice. The mistake views show common form errors; they are not coaching or injury advice.';

  @override
  String get openFailedTitle => 'Couldn’t load the animation';

  @override
  String get openFailedBody => 'The download didn’t finish. Please try again.';

  @override
  String get noConnectionTitle => 'No connection';

  @override
  String get noConnectionBody =>
      'Connect to Wi-Fi or mobile data to load this animation. Animations you have already opened work offline.';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get migTitle => 'Your exercises';

  @override
  String migLeadList(int count) {
    return 'FitSanny now has a list of $count exercises, each with a 3D preview.';
  }

  @override
  String migLeadCompared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'We compared your $n exercises with it.',
      one: 'We compared your $n exercise with it.',
    );
    return '$_temp0';
  }

  @override
  String get migMatched => 'matched to the exercise list';

  @override
  String get migMatchedBody =>
      'Same exercises, same history. Your logs, trainings and goals keep working as before.';

  @override
  String get migArchived => 'kept under Archived';

  @override
  String get migArchivedBody =>
      'They stay in your history, and you can still pick them when you add an exercise.';

  @override
  String migReview(int n) {
    return 'Review the $n matches';
  }

  @override
  String get migReviewHint =>
      'Untick an exercise to keep it under Archived instead.';

  @override
  String migMatchedTo(String name) {
    return 'Matched to: $name';
  }

  @override
  String get migDone => 'Done';

  @override
  String migCount(int m, int a) {
    return '$m matched, $a kept under Archived';
  }

  @override
  String get migConfirm => 'Confirm';

  @override
  String get migWorking => 'Updating…';

  @override
  String get migTryAgain => 'Try again';

  @override
  String get migAllSet => 'Your exercises are updated';

  @override
  String migAllSetBody(int m, int a) {
    return 'Matched to the exercise list: $m. Kept under Archived: $a. Your logs look the same as before.';
  }

  @override
  String get migContinue => 'Continue';

  @override
  String get migError => 'We couldn’t finish updating';

  @override
  String get migErrorBody =>
      'Your exercises are exactly as they were. Try again when you’re ready.';

  @override
  String get previewBodyTitle => '3D preview body';

  @override
  String get previewBodyHint => 'Used in exercise previews.';

  @override
  String get female => 'Female';

  @override
  String get male => 'Male';

  @override
  String get licences => 'Licences';

  @override
  String get licencesRegion => 'Licence texts';

  @override
  String get licenceSection1 => 'Exercises, animations and body models';

  @override
  String get licenceSection2 => 'Gym machine and bench models (gym3d)';

  @override
  String get muscleAbductors => 'Abductors';

  @override
  String get muscleAdductors => 'Adductors';

  @override
  String get muscleBiceps => 'Biceps';

  @override
  String get muscleCalves => 'Calves';

  @override
  String get muscleChest => 'Chest';

  @override
  String get muscleCore => 'Core';

  @override
  String get muscleForearms => 'Forearms';

  @override
  String get muscleFrontDelts => 'Front Delts';

  @override
  String get muscleGlutes => 'Glutes';

  @override
  String get muscleHamstrings => 'Hamstrings';

  @override
  String get muscleHipFlexors => 'Hip Flexors';

  @override
  String get muscleLats => 'Lats';

  @override
  String get muscleLowerBack => 'Lower Back';

  @override
  String get muscleNeck => 'Neck';

  @override
  String get muscleObliques => 'Obliques';

  @override
  String get muscleQuads => 'Quads';

  @override
  String get muscleRearDelts => 'Rear Delts';

  @override
  String get muscleSideDelts => 'Side Delts';

  @override
  String get muscleTibialis => 'Tibialis';

  @override
  String get muscleTraps => 'Traps';

  @override
  String get muscleTriceps => 'Triceps';

  @override
  String get muscleUpperBack => 'Upper Back';
}
