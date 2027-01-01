import 'package:equatable/equatable.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:fitsanny/utils/exercise_name_matching.dart';
import 'package:sqflite/sqflite.dart';

enum PickerItemKind {
  /// An entry of the bundled list. Shown with the library name.
  library,

  /// An exercise the user created. Shown with the user's name.
  custom,

  /// A user exercise that matched nothing in the catalog. Still pickable.
  archived,
}

/// One row of the exercise picker.
class PickerItem extends Equatable {
  const PickerItem({
    required this.kind,
    required this.name,
    this.catalog,
    this.exerciseName,
    this.usedLogCount = 0,
  });

  final PickerItemKind kind;

  /// Name to display: the library name for [PickerItemKind.library], else the
  /// user's own name.
  final String name;

  /// The catalog entry, for library rows.
  final CatalogExercise? catalog;

  /// The stored exercise. Null for a library row nobody picked yet.
  final ExerciseName? exerciseName;

  /// Logs that use this exercise. Only filled for archived rows.
  final int usedLogCount;

  @override
  List<Object?> get props => [kind, name, catalog, exerciseName, usedLogCount];
}

/// Builds the picker list from the catalog and the user's exercises.
///
/// UI -> Cubit -> this repository -> database. Creating an exercise stays in
/// `ExerciseNameRepository.addExerciseName` and gives a custom exercise.
class ExercisePickerRepository {
  ExercisePickerRepository(Database database, CatalogRepository catalog)
    : _database = database,
      _catalogRepository = catalog;

  final Database _database;
  final CatalogRepository _catalogRepository;

  static final String _exerciseNameTable = getDatabaseTable(
    DatabaseTablesEnum.exerciseName,
  );

  /// Library entries, the user's own exercises, then archived ones, each group
  /// sorted by name. With a [query] only matches are returned, ignoring case,
  /// spaces and punctuation; library rows also match on muscle names.
  Future<List<PickerItem>> pickerList({String query = ''}) async {
    final catalog = await _catalogRepository.load();
    final rows = await _database.query(_exerciseNameTable, orderBy: 'id');
    final stored = [for (final row in rows) ExerciseName.fromMap(row)];
    final usage = await _usedLogCounts();
    final queryKey = exerciseSearchKey(query);

    // One stored exercise represents a library entry; the first one linked.
    final linked = <String, ExerciseName>{};
    final custom = <ExerciseName>[];
    final archived = <ExerciseName>[];
    for (final exercise in stored) {
      final id = exercise.catalogId;
      if (id != null && catalog.byId(id) != null) {
        if (linked.containsKey(id)) {
          custom.add(exercise);
        } else {
          linked[id] = exercise;
        }
      } else if (exercise.archived) {
        archived.add(exercise);
      } else {
        custom.add(exercise);
      }
    }

    bool matches(String name) =>
        queryKey.isEmpty || exerciseSearchKey(name).contains(queryKey);

    final libraryMatches = {
      for (final entry in catalog.search(query)) entry.id,
      // A library row also answers to the user's own name for it.
      for (final entry in linked.entries)
        if (matches(entry.value.name)) entry.key,
    };
    final library = [
      for (final entry in catalog.exercises)
        if (libraryMatches.contains(entry.id))
          PickerItem(
            kind: PickerItemKind.library,
            name: entry.name,
            catalog: entry,
            exerciseName: linked[entry.id],
          ),
    ];
    final own = [
      for (final exercise in custom)
        if (matches(exercise.name))
          PickerItem(
            kind: PickerItemKind.custom,
            name: exercise.name,
            exerciseName: exercise,
          ),
    ];
    final archivedItems = [
      for (final exercise in archived)
        if (matches(exercise.name))
          PickerItem(
            kind: PickerItemKind.archived,
            name: exercise.name,
            exerciseName: exercise,
            usedLogCount: usage[exercise.id] ?? 0,
          ),
    ];

    int byName(PickerItem a, PickerItem b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return [
      ...([...library, ...own]..sort(byName)),
      ...(archivedItems..sort(byName)),
    ];
  }

  /// The `exercise_name` id to log against for [item]. A library row nobody
  /// picked yet is stored now, under the library name and linked to the entry.
  ///
  /// If the user already has an exercise with exactly that name, it is reused
  /// and linked instead of creating a second one (names are unique).
  Future<int> resolveExerciseNameId(PickerItem item) async {
    final existing = item.exerciseName;
    if (existing != null) return existing.id;
    final entry = item.catalog;
    if (entry == null) {
      throw ArgumentError('Picker item has neither an exercise nor a catalog');
    }
    return _database.transaction((txn) async {
      final linked = await txn.query(
        _exerciseNameTable,
        columns: ['id'],
        where: 'catalog_id = ?',
        whereArgs: [entry.id],
        orderBy: 'id',
        limit: 1,
      );
      if (linked.isNotEmpty) return linked.single['id'] as int;

      final sameName = await txn.query(
        _exerciseNameTable,
        columns: ['id'],
        where: 'name = ?',
        whereArgs: [entry.name],
      );
      final int id;
      if (sameName.isNotEmpty) {
        id = sameName.single['id'] as int;
        await txn.update(
          _exerciseNameTable,
          {'catalog_id': entry.id, 'archived': 0},
          where: 'id = ?',
          whereArgs: [id],
        );
      } else {
        id = await txn.insert(_exerciseNameTable, {
          'name': entry.name,
          'catalog_id': entry.id,
        });
      }
      await txn.rawInsert(
        'INSERT INTO exercise (exercise_name_id, reps, kgs) '
        'SELECT ?, 0, 0.0 WHERE NOT EXISTS '
        '(SELECT 1 FROM exercise WHERE exercise_name_id = ?)',
        [id, id],
      );
      return id;
    });
  }

  /// Number of distinct logs that contain each exercise name, by name id.
  Future<Map<int, int>> _usedLogCounts() async {
    final rows = await _database.rawQuery('''
      SELECT e.exercise_name_id AS name_id, COUNT(DISTINCT s.log_id) AS logs
      FROM ${getDatabaseTable(DatabaseTablesEnum.set)} s
      JOIN ${getDatabaseTable(DatabaseTablesEnum.exercise)} e
        ON e.id = s.exercise_id
      WHERE e.exercise_name_id IS NOT NULL
      GROUP BY e.exercise_name_id
    ''');
    return {for (final row in rows) row['name_id'] as int: row['logs'] as int};
  }
}
