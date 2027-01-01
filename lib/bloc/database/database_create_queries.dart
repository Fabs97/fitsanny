import 'package:fitsanny/utils/database_constants.dart';

final String createExerciseNameTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT UNIQUE,
  catalog_id TEXT,
  archived INTEGER NOT NULL DEFAULT 0
)
''';

/// One row once the one-time mapping of user exercises to the catalog ran.
/// No row means it is still pending.
final String createCatalogMigrationTableQuery =
    '''
CREATE TABLE IF NOT EXISTS ${getDatabaseTable(DatabaseTablesEnum.catalogMigration)}(
  id INTEGER PRIMARY KEY CHECK (id = 1),
  catalog_version TEXT NOT NULL,
  matched INTEGER NOT NULL,
  archived INTEGER NOT NULL,
  completed_at TEXT NOT NULL
)
''';

final String createExerciseTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.exercise)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_name_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_name_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(id)
)
''';

final String createTrainingTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.training)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT,
  description TEXT
)
''';
final String createTrainingExercisesTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.trainingExercise)}(
  training_id INTEGER,
  exercise_id INTEGER,
  position INTEGER NOT NULL DEFAULT 0,
  planned_sets INTEGER NOT NULL DEFAULT 3,
  FOREIGN KEY(training_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.training)}(id) ON DELETE CASCADE,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exercise)}(id)
)
''';
final String createLoggerTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.log)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  training_id INTEGER,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(training_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.training)}(id) ON DELETE CASCADE
)
''';
final String createSetTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.set)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  log_id INTEGER,
  reps INTEGER,
  kgs REAL,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exercise)}(id),
  FOREIGN KEY(log_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.log)}(id) ON DELETE CASCADE
)
    ''';

final String createGoalTableQuery =
    '''
CREATE TABLE ${getDatabaseTable(DatabaseTablesEnum.goal)}(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id INTEGER,
  reps INTEGER,
  kgs REAL,
  target_type TEXT,
  FOREIGN KEY(exercise_id) REFERENCES ${getDatabaseTable(DatabaseTablesEnum.exerciseName)}(id)
)
''';
