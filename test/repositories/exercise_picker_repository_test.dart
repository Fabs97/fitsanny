import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/catalog.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/repositories/exercise_name_repository.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

CatalogExercise _entry(String id, String name, List<String> muscles) =>
    CatalogExercise(
      id: id,
      name: name,
      muscles: [
        for (final muscle in muscles) CatalogMuscle(name: muscle, share: 1),
      ],
      mistakes: const [],
      frames: 60,
      fps: 30,
      set: 'a_set',
    );

void main() {
  late Database database;
  late ExercisePickerRepository picker;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openDatabase(
      inMemoryDatabasePath,
      version: DatabaseCubit.version,
      onCreate: (db, _) async {
        for (final query in [
          'CREATE TABLE exercise_name(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE, catalog_id TEXT, archived INTEGER NOT NULL DEFAULT 0)',
          'CREATE TABLE exercise(id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_name_id INTEGER, reps INTEGER, kgs REAL)',
          'CREATE TABLE log(id INTEGER PRIMARY KEY AUTOINCREMENT)',
          'CREATE TABLE sets(id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_id INTEGER, log_id INTEGER, reps INTEGER, kgs REAL)',
        ]) {
          await db.execute(query);
        }
      },
    );
    final catalog = Catalog([
      _entry('barbell-row', 'Barbell Row', ['Lats', 'Upper Back']),
      _entry('seated-cable-row', 'Seated Cable Row', ['Lats']),
      _entry('pull-up', 'Pull-Up', ['Lats', 'Biceps']),
      _entry('curl', 'Bicep Curl', ['Biceps']),
    ]);
    picker = ExercisePickerRepository(database, _FixedCatalog(catalog));
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> insertName(
    String name, {
    String? catalogId,
    bool archived = false,
  }) => database.insert('exercise_name', {
    'name': name,
    'catalog_id': catalogId,
    'archived': archived ? 1 : 0,
  });

  Future<void> logSet(int nameId, int logId) async {
    final exerciseId = await database.insert('exercise', {
      'exercise_name_id': nameId,
      'reps': 0,
      'kgs': 0.0,
    });
    await database.insert('sets', {
      'exercise_id': exerciseId,
      'log_id': logId,
      'reps': 5,
      'kgs': 50.0,
    });
  }

  List<(PickerItemKind, String)> summary(List<PickerItem> items) => [
    for (final item in items) (item.kind, item.name),
  ];

  test('lists library entries, then custom, then archived, by name', () async {
    await insertName('Zercher Walk');
    await insertName('Old Move', archived: true);
    await insertName('Ab Wheel');

    expect(summary(await picker.pickerList()), [
      (PickerItemKind.custom, 'Ab Wheel'),
      (PickerItemKind.library, 'Barbell Row'),
      (PickerItemKind.library, 'Bicep Curl'),
      (PickerItemKind.library, 'Pull-Up'),
      (PickerItemKind.library, 'Seated Cable Row'),
      (PickerItemKind.custom, 'Zercher Walk'),
      (PickerItemKind.archived, 'Old Move'),
    ]);
  });

  test(
    'a linked library row shows the library name and uses the user exercise',
    () async {
      final id = await insertName('my rows', catalogId: 'barbell-row');

      final items = await picker.pickerList();

      final row = items.singleWhere(
        (item) => item.catalog?.id == 'barbell-row',
      );
      expect(row.name, 'Barbell Row');
      expect(row.exerciseName?.id, id);
      expect(row.exerciseName?.name, 'my rows');
      // The entry is not listed twice.
      expect(items.where((item) => item.name == 'my rows'), isEmpty);
      expect(await picker.resolveExerciseNameId(row), id);
    },
  );

  test(
    'a second user exercise linked to the same entry stays pickable',
    () async {
      await insertName('Rows', catalogId: 'barbell-row');
      await insertName('Rows 2', catalogId: 'barbell-row');

      final items = await picker.pickerList();

      expect(
        items.where((item) => item.catalog?.id == 'barbell-row'),
        hasLength(1),
      );
      expect(
        items.singleWhere((item) => item.name == 'Rows 2').kind,
        PickerItemKind.custom,
      );
    },
  );

  test('archived rows are listed with their log count', () async {
    final used = await insertName('Used', archived: true);
    final unused = await insertName('Unused', archived: true);
    await database.insert('log', {'id': 1});
    await database.insert('log', {'id': 2});
    await logSet(used, 1);
    await logSet(used, 1);
    await logSet(used, 2);

    final items = await picker.pickerList();

    expect(items.singleWhere((item) => item.name == 'Used').usedLogCount, 2);
    expect(items.singleWhere((item) => item.name == 'Unused').usedLogCount, 0);
    expect(
      items.singleWhere((item) => item.name == 'Unused').exerciseName?.id,
      unused,
    );
  });

  group('search', () {
    test('ignores case, spaces and punctuation', () async {
      expect(
        [
          for (final item in await picker.pickerList(query: 'PULL UP'))
            item.name,
        ],
        ['Pull-Up'],
      );
      expect(
        [
          for (final item in await picker.pickerList(query: 'pullup'))
            item.name,
        ],
        ['Pull-Up'],
      );
      expect(
        [
          for (final item in await picker.pickerList(query: 'seated-cable'))
            item.name,
        ],
        ['Seated Cable Row'],
      );
    });

    test('matches muscle names', () async {
      expect(
        [
          for (final item in await picker.pickerList(query: 'biceps'))
            item.name,
        ],
        ['Bicep Curl', 'Pull-Up'],
      );
    });

    test('finds custom and archived exercises too', () async {
      await insertName('Row Machine');
      await insertName('Old Row', archived: true);

      expect(summary(await picker.pickerList(query: 'row')), [
        (PickerItemKind.library, 'Barbell Row'),
        (PickerItemKind.custom, 'Row Machine'),
        (PickerItemKind.library, 'Seated Cable Row'),
        (PickerItemKind.archived, 'Old Row'),
      ]);
    });

    test('a library row also answers to the name the user gave it', () async {
      await insertName('Bent Over Thing', catalogId: 'barbell-row');

      expect(
        [
          for (final item in await picker.pickerList(query: 'bent over'))
            item.name,
        ],
        ['Barbell Row'],
      );
    });

    test('no match gives an empty list', () async {
      expect(await picker.pickerList(query: 'zzz'), isEmpty);
    });
  });

  group('create exercise', () {
    test('a created exercise is listed as the user\'s own', () async {
      await ExerciseNameRepository(database).addExerciseName('My Move');

      expect(summary(await picker.pickerList(query: 'my move')), [
        (PickerItemKind.custom, 'My Move'),
      ]);
    });
  });

  group('resolveExerciseNameId', () {
    test(
      'stores an unpicked library entry once under the library name',
      () async {
        final item = (await picker.pickerList(query: 'curl')).single;
        expect(item.exerciseName, isNull);

        final id = await picker.resolveExerciseNameId(item);
        final again = await picker.resolveExerciseNameId(item);

        expect(again, id);
        expect(await database.query('exercise_name'), [
          {'id': id, 'name': 'Bicep Curl', 'catalog_id': 'curl', 'archived': 0},
        ]);
        expect(await database.query('exercise'), hasLength(1));
        // Now the entry carries the stored exercise.
        expect(
          (await picker.pickerList(query: 'curl')).single.exerciseName?.id,
          id,
        );
      },
    );

    test(
      'links an existing exercise of the same name instead of duplicating it',
      () async {
        final id = await insertName('Bicep Curl', archived: true);

        final item = (await picker.pickerList(
          query: 'curl',
        )).firstWhere((item) => item.catalog != null);
        expect(await picker.resolveExerciseNameId(item), id);

        expect(await database.query('exercise_name'), [
          {'id': id, 'name': 'Bicep Curl', 'catalog_id': 'curl', 'archived': 0},
        ]);
      },
    );

    test('a custom or archived item resolves to its own id', () async {
      final id = await insertName('Old', archived: true);
      final item = (await picker.pickerList(query: 'old')).single;

      expect(await picker.resolveExerciseNameId(item), id);
    });
  });
}

/// A catalog repository that serves an in-memory [Catalog].
class _FixedCatalog extends CatalogRepository {
  _FixedCatalog(this._catalog);

  final Catalog _catalog;

  @override
  Future<Catalog> load() async => _catalog;
}
