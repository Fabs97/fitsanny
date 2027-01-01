// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String homeGreeting(String timeOfDay) {
    return 'Guten $timeOfDay, Sanny';
  }

  @override
  String get homeTimeOfDayMorning => 'Morgen';

  @override
  String get homeTimeOfDayAfternoon => 'Nachmittag';

  @override
  String get homeTimeOfDayEvening => 'Abend';

  @override
  String get homeSubtitle =>
      'Sieht nach einem guten Moment für ein Training aus';

  @override
  String reps(int count) {
    return '$count Wdh.';
  }

  @override
  String get trainingHistoryTitle => 'Trainingsverlauf';

  @override
  String get noLogsFound => 'Keine Einträge in den letzten 30 Tagen.';

  @override
  String setsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sätze',
      one: '$count Satz',
    );
    return '$_temp0';
  }

  @override
  String get dateLabel => 'Datum';

  @override
  String get addSetButton => '+ Satz';

  @override
  String addSetTo(String exercise) {
    return 'Satz zu $exercise hinzufügen';
  }

  @override
  String setAddedTo(int n, String exercise) {
    return 'Satz $n zu $exercise hinzugefügt';
  }

  @override
  String removeSetN(int n) {
    return 'Satz $n entfernen';
  }

  @override
  String setRemovedFrom(int n, String exercise) {
    return 'Satz $n aus $exercise entfernt';
  }

  @override
  String get undoAction => 'Rückgängig';

  @override
  String get kgUnit => 'kg';

  @override
  String get repsUnit => 'Wdh.';

  @override
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get myGoalsTitle => 'Meine Ziele';

  @override
  String get noGoalsSetYet => 'Noch keine Ziele';

  @override
  String goalSubtitle(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps Wdh.';
  }

  @override
  String goalSubtitleFreeWeight(int reps) {
    return 'Freies Gewicht × $reps Wdh.';
  }

  @override
  String get addGoalTitle => 'Ziel hinzufügen';

  @override
  String get editGoalTitle => 'Ziel bearbeiten';

  @override
  String get confirmDeleteGoalTitle => 'Ziel löschen?';

  @override
  String get confirmDeleteGoalMessage =>
      'Dieses Ziel wird entfernt. Das kann nicht rückgängig gemacht werden.';

  @override
  String get exerciseLabel => 'Übung';

  @override
  String get targetRepsLabel => 'Ziel-Wdh.';

  @override
  String get targetKgsLabel => 'Zielgewicht (kg)';

  @override
  String get loading => 'Laden...';

  @override
  String get updateTrainingTitle => 'Training bearbeiten';

  @override
  String get noTrainingsAvailable =>
      'Füge eins hinzu, um deine Sätze einzutragen.';

  @override
  String get addTraining => 'Training hinzufügen';

  @override
  String get exerciseNameLabel => 'Übungsname';

  @override
  String get titleLabel => 'Titel';

  @override
  String get descriptionLabel => 'Beschreibung';

  @override
  String get addExercise => 'Übung hinzufügen';

  @override
  String get chooseTrainingHint => 'Training auswählen';

  @override
  String setLabel(int count) {
    return 'Satz $count';
  }

  @override
  String get kgsLabel => 'Gewicht (kg)';

  @override
  String get repsLabel => 'Wdh.';

  @override
  String errorPrefix(String message) {
    return 'Fehler: $message';
  }

  @override
  String get deletedBackupFailed =>
      'Training gelöscht, aber das Backup ist fehlgeschlagen.';

  @override
  String get deleteTrainingTitle => 'Training löschen?';

  @override
  String deleteTrainingMessage(String title) {
    return '\"$title\" und sein Trainingsverlauf werden dauerhaft gelöscht. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get exerciseSavedBackupFailed =>
      'Übung gespeichert, aber das Backup ist fehlgeschlagen.';

  @override
  String get homeTooltip => 'Startseite';

  @override
  String get trainingTooltip => 'Training';

  @override
  String get logTooltip => 'Protokoll';

  @override
  String get startLogTooltip => 'Protokoll starten';

  @override
  String get goalsTooltip => 'Ziele';

  @override
  String get pleaseChooseTraining => 'Wähle zuerst ein Training';

  @override
  String get goalTypeLabel => 'Zieltyp';

  @override
  String get goalTypeReps => 'Wiederholungen';

  @override
  String get goalTypeWeight => 'Gewicht';

  @override
  String get setsLabel => 'Sätze';

  @override
  String get reorderExerciseTooltip => 'Übung neu anordnen';

  @override
  String get deleteExerciseTitle => 'Übung löschen?';

  @override
  String get deleteExerciseMessage =>
      'Diese Übung wird aus dem Training entfernt.';

  @override
  String get calendarTooltip => 'Kalender';

  @override
  String get calendarTitle => 'Leistungskalender';

  @override
  String get previousMonthTooltip => 'Vorheriger Monat';

  @override
  String get nextMonthTooltip => 'Nächster Monat';

  @override
  String monthlyWorkouts(int count) {
    return 'Trainingseinheiten in diesem Monat: $count';
  }

  @override
  String get volumeChartTitle => 'Tägliches Volumen';

  @override
  String totalVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Gesamtvolumen: $volumeString kg';
  }

  @override
  String dailyVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Volumen am ausgewählten Tag: $volumeString kg';
  }

  @override
  String get dailyDetails => 'Tagesdetails';

  @override
  String get exerciseProgressDetails => 'Übungsfortschritt im Detail';

  @override
  String get selectExercise => 'Übung auswählen';

  @override
  String startingWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Startgewicht: $weightString kg';
  }

  @override
  String latestWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Letztes Gewicht: $weightString kg';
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

    return 'Veränderung: $changeString kg ($percentString%)';
  }

  @override
  String get noExerciseHistory =>
      'Keine gespeicherten Leistungen für diese Übung.';

  @override
  String get noExerciseSessionsThisMonth =>
      'Keine Einheiten für diese Übung in diesem Monat.';

  @override
  String get noWorkoutsThisMonth => 'Keine Trainingseinheiten in diesem Monat.';

  @override
  String get noWorkoutsOnDay => 'Keine Trainingseinheiten an diesem Tag.';

  @override
  String get unknownTraining => 'Trainingseinheit';

  @override
  String goalProgress(double current, double target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString von $targetString kg';
  }

  @override
  String goalProgressReps(int current, int target) {
    return '$current von $target Wdh.';
  }

  @override
  String weightValue(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return '$weightString kg';
  }

  @override
  String get noLogsTitle => 'Noch keine Einträge';

  @override
  String get newLogTooltip => 'Neuer Eintrag';

  @override
  String get setColumn => 'Satz';

  @override
  String get noGoalsHint =>
      'Setze ein Zielgewicht oder Ziel-Wdh. für eine Übung.';

  @override
  String get noTrainingsTitle => 'Noch keine Trainings';

  @override
  String exercisesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Übungen',
      one: '$count Übung',
    );
    return '$_temp0';
  }

  @override
  String workoutsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Trainings',
      one: '$count Training',
    );
    return '$_temp0';
  }

  @override
  String exerciseNumber(int count) {
    return 'Übung $count';
  }

  @override
  String get newExerciseTitle => 'Neue Übung';

  @override
  String get create => 'Neu';

  @override
  String get noExercisesFound => 'Keine Übungen gefunden';

  @override
  String get noTrainingsFound => 'Keine Trainings gefunden';

  @override
  String get unknownExercise => 'Unbekannte Übung';

  @override
  String get invalidNumber => 'Gib eine gültige Zahl ein';

  @override
  String get titleRequired => 'Gib einen Titel ein';

  @override
  String get increaseTooltip => 'Erhöhen';

  @override
  String get decreaseTooltip => 'Verringern';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get delete => 'Löschen';

  @override
  String logSavedBackupFailed(String message) {
    return 'Eintrag gespeichert, aber die Sicherung ist fehlgeschlagen: $message';
  }

  @override
  String get deleteGoal => 'Ziel löschen';

  @override
  String get goalWeightError =>
      'Gib ein Gewicht von mindestens 0 kg ein. Nutze 0 kg für freies Gewicht.';

  @override
  String get goalRepsError => 'Gib die Wiederholungen als ganze Zahl ein.';

  @override
  String get goalProgressLabel => 'Fortschritt';

  @override
  String goalTargetLine(String target) {
    return 'Ziel: $target';
  }

  @override
  String goalLastLogged(String value, String date) {
    return 'Zuletzt protokolliert: $value am $date';
  }

  @override
  String goalLastLoggedNoDate(String value) {
    return 'Zuletzt protokolliert: $value';
  }

  @override
  String get goalNotLoggedYet => 'Noch nicht protokolliert';

  @override
  String get goalNotLoggedHint =>
      'Protokolliere diese Übung, um hier deinen Fortschritt zu sehen.';

  @override
  String goalDeltaWeightUp(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '+$kgsString kg zum letzten Mal';
  }

  @override
  String goalDeltaWeightDown(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '−$kgsString kg zum letzten Mal';
  }

  @override
  String get goalDeltaWeightSame => 'Gleiches Gewicht wie beim letzten Mal';

  @override
  String goalDeltaRepsUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count Wdh. zum letzten Mal',
      one: '+$count Wdh. zum letzten Mal',
    );
    return '$_temp0';
  }

  @override
  String goalDeltaRepsDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '−$count Wdh. zum letzten Mal',
      one: '−$count Wdh. zum letzten Mal',
    );
    return '$_temp0';
  }

  @override
  String get goalDeltaRepsSame => 'Gleiche Wiederholungen wie beim letzten Mal';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileGoalsLabel => 'Ziele';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get languageLabel => 'Sprache';

  @override
  String get exportData => 'Daten exportieren';

  @override
  String get exportDataHint => 'Eine Kopie deiner Datenbank speichern';

  @override
  String get exportSaved => 'Datenbankexport gespeichert';

  @override
  String get exportFailed => 'Export fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get homeUpNext => 'Als Nächstes';

  @override
  String homeLastDone(String date) {
    return 'zuletzt am $date';
  }

  @override
  String get homeNotDoneYet => 'noch nie gemacht';

  @override
  String homeExercisePreview(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere',
      one: '1 weitere',
    );
    return '$names und $_temp0';
  }

  @override
  String get homeChooseAnotherTraining => 'Anderes Training wählen';

  @override
  String get homeSinceLastTime => 'Seit dem letzten Mal';

  @override
  String homeVolumeLabel(String training, String date) {
    return 'Volumen · $training, $date';
  }

  @override
  String homeHeaviestSetLabel(String exercise) {
    return 'Schwerster Satz · $exercise';
  }

  @override
  String homeDeltaVsLastTime(String delta) {
    return '$delta kg zum letzten Mal';
  }

  @override
  String get homeDeltaSameAsLastTime => 'Wie beim letzten Mal';

  @override
  String get homeGoalsTitle => 'Ziele';

  @override
  String get homeSeeAll => 'Alle anzeigen';

  @override
  String homeGoalDeltaKg(String delta) {
    return '$delta kg in 30 Tagen';
  }

  @override
  String homeGoalDeltaReps(String delta) {
    return '$delta Wdh. in 30 Tagen';
  }

  @override
  String get homeGoalDeltaSame => 'Wie vor 30 Tagen';

  @override
  String setsLoggedProgress(int logged, int total) {
    return '$logged von $total Sätzen erfasst';
  }

  @override
  String get logSet => 'Satz erfassen';

  @override
  String setLoggedLabel(int count) {
    return 'Satz $count erfasst';
  }

  @override
  String get markSetNotLogged => 'Als nicht erfasst markieren';

  @override
  String get searchExercisesHint => 'Übungen suchen';

  @override
  String get recentExercises => 'Zuletzt';

  @override
  String get allExercises => 'Alle Übungen';

  @override
  String get createExercise => 'Übung erstellen';

  @override
  String lastTimeReps(int reps, String date) {
    return 'Letztes Mal $reps Wdh. · $date';
  }

  @override
  String lastTimeSet(String kgs, int reps, String date) {
    return 'Letztes Mal $kgs kg × $reps Wdh. · $date';
  }

  @override
  String logSetN(int n) {
    return 'Satz $n erfassen';
  }

  @override
  String updateSetN(int n) {
    return 'Satz $n aktualisieren';
  }

  @override
  String allSetsLogged(int total) {
    return 'Alle $total Sätze erfasst';
  }

  @override
  String get saveLog => 'Protokoll speichern';

  @override
  String dockSetTitle(String exercise, int index, int total) {
    return '$exercise · Satz $index von $total';
  }

  @override
  String get discardLogTitle => 'Dieses Protokoll verwerfen?';

  @override
  String discardLogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count erfasste Sätze gehen verloren. Erfasse weiter, um dort fortzufahren, wo du aufgehört hast.',
      one:
          '$count erfasster Satz geht verloren. Erfasse weiter, um dort fortzufahren, wo du aufgehört hast.',
    );
    return '$_temp0';
  }

  @override
  String get keepLogging => 'Weiter erfassen';

  @override
  String get discardLog => 'Verwerfen';

  @override
  String captionAlsoSet(String sets, String what) {
    return 'Auch Satz $sets → $what';
  }

  @override
  String captionAlsoChanged(String sets) {
    return 'Auch geändert: Satz $sets';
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
    return '$reps Wdh.';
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
    return '$from bis $to';
  }

  @override
  String announceSetLogged(int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Satz $n erfasst, $kgsString Kilogramm, $reps Wiederholungen.';
  }

  @override
  String announceAlsoSet(String sets, String what) {
    return 'Auch Satz $sets jetzt $what.';
  }

  @override
  String announceAlsoChanged(String sets) {
    return 'Auch geändert: Satz $sets.';
  }

  @override
  String announceNextSet(String exercise, int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Als Nächstes: $exercise, Satz $n, $kgsString Kilogramm, $reps Wiederholungen.';
  }

  @override
  String get announceAllSetsLogged =>
      'Alle Sätze erfasst. Protokoll speichern.';

  @override
  String pickerPreviewTooltip(String name) {
    return '3D-Vorschau von $name';
  }

  @override
  String get archivedGroup => 'Archiviert';

  @override
  String archivedUsedLogs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Protokollen verwendet',
      one: 'In $count Protokoll verwendet',
    );
    return '$_temp0';
  }

  @override
  String get archivedUnused => 'In keinem Protokoll verwendet';

  @override
  String get yourExercise => 'Deine Übung';

  @override
  String createNamed(String q) {
    return '„$q“ erstellen';
  }

  @override
  String get playerPlay => 'Abspielen';

  @override
  String get playerPause => 'Pause';

  @override
  String playerDownloading(int p) {
    return 'Wird geladen… $p %';
  }

  @override
  String playerBodyLine(String body) {
    return 'Körper: $body. Ändere ihn im Profil.';
  }

  @override
  String get playerStageLabel => '3D-Vorschau der Übung';

  @override
  String mistakeStage(String label) {
    return 'Häufiger Fehler: $label';
  }

  @override
  String get formLabel => 'Ausführung';

  @override
  String get formGood => 'Saubere Ausführung';

  @override
  String get formMistake => 'Häufiger Fehler';

  @override
  String get whichMistake => 'Welcher Fehler';

  @override
  String get speedLabel => 'Geschwindigkeit';

  @override
  String get musclesTitle => 'Muskeln';

  @override
  String get muscleMain => 'Haupt';

  @override
  String get muscleSupport => 'Unterstützend';

  @override
  String get infoApprox =>
      'Die Animation ist eine Annäherung; der Körper kann sich leicht mit Geräten überschneiden.';

  @override
  String get infoColours =>
      'Die Farben zeigen, welche Muskeln arbeiten und ungefähr wie stark, keine gemessene Aktivierung.';

  @override
  String get aboutTitle => 'Über diese Animationen';

  @override
  String get aboutBody =>
      'Die Bewegungen werden aus Schlüsselposen berechnet, nicht aufgezeichnet, und dem Körpermodell fehlt das Zehengelenk. Schnelle Wiederholungen können weich wirken. Das ist keine medizinische Beratung. Die Fehleransichten zeigen häufige Ausführungsfehler; sie sind keine Trainings- oder Verletzungsberatung.';

  @override
  String get openFailedTitle => 'Die Animation konnte nicht geladen werden';

  @override
  String get openFailedBody =>
      'Der Download wurde nicht abgeschlossen. Bitte versuche es erneut.';

  @override
  String get noConnectionTitle => 'Keine Verbindung';

  @override
  String get noConnectionBody =>
      'Verbinde dich mit WLAN oder mobilen Daten, um diese Animation zu laden. Bereits geöffnete Animationen funktionieren offline.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get close => 'Schließen';

  @override
  String get migTitle => 'Deine Übungen';

  @override
  String migLeadList(int count) {
    return 'FitSanny hat jetzt eine Liste mit $count Übungen, jede mit einer 3D-Vorschau.';
  }

  @override
  String migLeadCompared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Wir haben deine $n Übungen mit der Liste verglichen.',
      one: 'Wir haben deine $n Übung mit der Liste verglichen.',
    );
    return '$_temp0';
  }

  @override
  String get migMatched => 'der Übungsliste zugeordnet';

  @override
  String get migMatchedBody =>
      'Gleiche Übungen, gleicher Verlauf. Deine Protokolle, Trainings und Ziele funktionieren wie zuvor.';

  @override
  String get migArchived => 'unter Archiviert behalten';

  @override
  String get migArchivedBody =>
      'Sie bleiben in deinem Verlauf, und du kannst sie weiterhin auswählen, wenn du eine Übung hinzufügst.';

  @override
  String migReview(int n) {
    return 'Die $n Zuordnungen prüfen';
  }

  @override
  String get migReviewHint =>
      'Entferne das Häkchen, um eine Übung stattdessen unter Archiviert zu behalten.';

  @override
  String migMatchedTo(String name) {
    return 'Zugeordnet zu: $name';
  }

  @override
  String get migDone => 'Fertig';

  @override
  String migCount(int m, int a) {
    return '$m zugeordnet, $a unter Archiviert behalten';
  }

  @override
  String get migConfirm => 'Bestätigen';

  @override
  String get migWorking => 'Wird aktualisiert…';

  @override
  String get migTryAgain => 'Erneut versuchen';

  @override
  String get migAllSet => 'Deine Übungen sind aktualisiert';

  @override
  String migAllSetBody(int m, int a) {
    return 'Der Übungsliste zugeordnet: $m. Unter Archiviert behalten: $a. Deine Protokolle sehen aus wie zuvor.';
  }

  @override
  String get migContinue => 'Weiter';

  @override
  String get migError => 'Die Aktualisierung konnte nicht abgeschlossen werden';

  @override
  String get migErrorBody =>
      'Deine Übungen sind genau so wie vorher. Versuche es erneut, wenn du bereit bist.';

  @override
  String get previewBodyTitle => '3D-Vorschaukörper';

  @override
  String get previewBodyHint => 'Wird in den Übungsvorschauen verwendet.';

  @override
  String get female => 'Weiblich';

  @override
  String get male => 'Männlich';

  @override
  String get licences => 'Lizenzen';

  @override
  String get licencesRegion => 'Lizenztexte';

  @override
  String get licenceSection1 => 'Übungen, Animationen und Körpermodelle';

  @override
  String get licenceSection2 => 'Modelle von Geräten und Bänken (gym3d)';

  @override
  String get muscleAbductors => 'Abduktoren';

  @override
  String get muscleAdductors => 'Adduktoren';

  @override
  String get muscleBiceps => 'Bizeps';

  @override
  String get muscleCalves => 'Waden';

  @override
  String get muscleChest => 'Brust';

  @override
  String get muscleCore => 'Rumpf';

  @override
  String get muscleForearms => 'Unterarme';

  @override
  String get muscleFrontDelts => 'Vordere Schultern';

  @override
  String get muscleGlutes => 'Gesäß';

  @override
  String get muscleHamstrings => 'Beinbeuger';

  @override
  String get muscleHipFlexors => 'Hüftbeuger';

  @override
  String get muscleLats => 'Latissimus';

  @override
  String get muscleLowerBack => 'Unterer Rücken';

  @override
  String get muscleNeck => 'Nacken';

  @override
  String get muscleObliques => 'Schräge Bauchmuskeln';

  @override
  String get muscleQuads => 'Quadrizeps';

  @override
  String get muscleRearDelts => 'Hintere Schultern';

  @override
  String get muscleSideDelts => 'Seitliche Schultern';

  @override
  String get muscleTibialis => 'Schienbeinmuskel';

  @override
  String get muscleTraps => 'Trapez';

  @override
  String get muscleTriceps => 'Trizeps';

  @override
  String get muscleUpperBack => 'Oberer Rücken';
}
