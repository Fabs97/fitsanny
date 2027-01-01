import 'dart:io';

import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/repositories/catalog_migration_repository.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// The schema as shipped in version 6, before exercise names could be linked.
const _version6Schema = [
  'CREATE TABLE exercise_name(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE)',
  'CREATE TABLE exercise(id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_name_id INTEGER, reps INTEGER, kgs REAL, FOREIGN KEY(exercise_name_id) REFERENCES exercise_name(id))',
  'CREATE TABLE training(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, description TEXT)',
  'CREATE TABLE training_exercises(training_id INTEGER, exercise_id INTEGER, position INTEGER NOT NULL DEFAULT 0, planned_sets INTEGER NOT NULL DEFAULT 3, FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE, FOREIGN KEY(exercise_id) REFERENCES exercise(id))',
  'CREATE TABLE log(id INTEGER PRIMARY KEY AUTOINCREMENT, training_id INTEGER, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(training_id) REFERENCES training(id) ON DELETE CASCADE)',
  'CREATE TABLE sets(id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_id INTEGER, log_id INTEGER, reps INTEGER, kgs REAL, FOREIGN KEY(exercise_id) REFERENCES exercise(id), FOREIGN KEY(log_id) REFERENCES log(id) ON DELETE CASCADE)',
  'CREATE TABLE goal(id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_id INTEGER, reps INTEGER, kgs REAL, target_type TEXT, FOREIGN KEY(exercise_id) REFERENCES exercise_name(id))',
];

// Names a user might have: two match the catalog (one by plural and
// punctuation), one does not. "Push Up" and "Muscle Up" exist upstream,
// "Squat" and "Bench Press" do not.
const _userRows = [
  // id, name
  (1, 'Squat'),
  (2, 'push-ups'),
  (3, 'MUSCLE UP'),
  (4, 'Bench Press'),
];

// The database a test opened, closed after it.
Database? opened;
Database get database => opened!;

void main() {
  late Directory directory;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('fitsanny_catalog');
    await databaseFactory.setDatabasesPath(directory.path);
  });

  tearDown(() async {
    await opened?.close();
    opened = null;
    await directory.delete(recursive: true);
  });

  /// A version 6 database file holding [_userRows], one log with a set for each.
  Future<String> writeVersion6Database(String path) async {
    final old = await openDatabase(
      path,
      version: 6,
      onCreate: (db, _) async {
        for (final query in _version6Schema) {
          await db.execute(query);
        }
        await db.insert('training', {'id': 1, 'title': 'Day'});
        await db.insert('log', {'id': 1, 'training_id': 1});
        for (final (id, name) in _userRows) {
          await db.insert('exercise_name', {'id': id, 'name': name});
          await db.insert('exercise', {
            'id': id + 100,
            'exercise_name_id': id,
            'reps': 0,
            'kgs': 0.0,
          });
          await db.insert('sets', {
            'exercise_id': id + 100,
            'log_id': 1,
            'reps': 5,
            'kgs': 60.0 + id,
          });
        }
        await db.insert('goal', {
          'exercise_id': 2,
          'reps': 10,
          'kgs': 0.0,
          'target_type': 'reps',
        });
      },
    );
    await old.close();
    return path;
  }

  Future<Database> openUpgraded(String path) async =>
      opened = await openDatabase(
        path,
        version: DatabaseCubit.version,
        onUpgrade: upgradeDatabase,
      );

  CatalogRepository catalogFromAsset() => CatalogRepository(
    loader: () => File(CatalogRepository.assetPath).readAsString(),
  );

  Future<List<Map<String, Object?>>> logRows(Database db) => db.rawQuery(
    'SELECT en.name, s.reps, s.kgs FROM sets s '
    'JOIN exercise e ON e.id = s.exercise_id '
    'JOIN exercise_name en ON en.id = e.exercise_name_id ORDER BY en.id',
  );

  group('upgrade from version 6', () {
    test(
      'keeps exercises, logs and goals and adds the catalog schema',
      () async {
        final path = await writeVersion6Database(join(directory.path, 'a.db'));
        final db = await openUpgraded(path);

        expect(await db.getVersion(), 7);
        expect(await db.query('exercise_name', orderBy: 'id'), [
          for (final (id, name) in _userRows)
            {'id': id, 'name': name, 'catalog_id': null, 'archived': 0},
        ]);
        expect(await logRows(db), [
          for (final (id, name) in _userRows)
            {'name': name, 'reps': 5, 'kgs': 60.0 + id},
        ]);
        expect((await db.query('goal')).single['exercise_id'], 2);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        // Nothing is mapped until the user goes through the one-time mapping.
        expect(
          await CatalogMigrationRepository(
            db,
            catalogFromAsset(),
            backup: () async {},
          ).isPending(),
          isTrue,
        );
      },
    );

    test('a database without exercises has nothing to map', () async {
      final path = join(directory.path, 'empty.db');
      final old = await openDatabase(
        path,
        version: 6,
        onCreate: (db, _) async {
          for (final query in _version6Schema) {
            await db.execute(query);
          }
        },
      );
      await old.close();

      final db = await openUpgraded(path);

      final result = await CatalogMigrationRepository(
        db,
        catalogFromAsset(),
        backup: () async {},
      ).getResult();
      expect(result?.matched, 0);
      expect(result?.archived, 0);
    });
  });

  group('restore of an old backup', () {
    test(
      'a version 6 backup restores and opens with the catalog schema',
      () async {
        final backups = join(directory.path, 'backups');
        final source = await writeVersion6Database(
          join(directory.path, 'source.db'),
        );
        final fileService = FileService(backupDirectory: backups);
        expect(await fileService.backupDatabase(source), isTrue);

        // A reinstall: the app database is gone, the backup is restored.
        final restoredPath = join(directory.path, 'fitsanny.db');
        expect(await fileService.restoreDatabase(restoredPath), isTrue);

        final cubit = DatabaseCubit();
        addTearDown(cubit.close);
        await cubit.initializeDatabase();
        opened = cubit.database!;

        expect(cubit.state, isA<LoadedDatabaseState>());
        expect(await database.getVersion(), 7);
        expect(await database.query('exercise_name', orderBy: 'id'), [
          for (final (id, name) in _userRows)
            {'id': id, 'name': name, 'catalog_id': null, 'archived': 0},
        ]);
        expect(await logRows(database), hasLength(_userRows.length));
        // The app no longer re-adds the old starter list next to the catalog.
        expect(await database.query('exercise_name'), hasLength(4));
      },
    );

    test(
      'a fresh install has nothing to map and no starter exercises',
      () async {
        // An empty file, as sqflite leaves it before the first onCreate.
        await (await openDatabase(join(directory.path, 'fitsanny.db'))).close();
        final cubit = DatabaseCubit();
        addTearDown(cubit.close);
        await cubit.initializeDatabase();
        opened = cubit.database!;

        expect(cubit.state, isA<LoadedDatabaseState>());
        expect(await database.query('exercise_name'), isEmpty);
        expect(
          await CatalogMigrationRepository(
            database,
            catalogFromAsset(),
            backup: () async {},
          ).isPending(),
          isFalse,
        );
      },
    );
  });

  group('one-time mapping', () {
    late CatalogMigrationRepository migration;
    late int backups;

    Future<void> openVersion6() async {
      final path = await writeVersion6Database(join(directory.path, 'm.db'));
      final db = await openUpgraded(path);
      backups = 0;
      migration = CatalogMigrationRepository(
        db,
        catalogFromAsset(),
        backup: () async => backups++,
      );
    }

    test('proposes matches without writing anything', () async {
      await openVersion6();

      final proposal = await migration.propose();

      expect(
        [for (final match in proposal.matches) match.exercise.name],
        ['push-ups', 'MUSCLE UP'],
      );
      expect(
        [for (final match in proposal.matches) match.catalog.id],
        ['push-up', 'muscle-up'],
      );
      expect(
        [for (final e in proposal.unmatched) e.name],
        ['Squat', 'Bench Press'],
      );
      expect(await migration.isPending(), isTrue);
      expect(
        await database.query('exercise_name', where: 'catalog_id IS NOT NULL'),
        isEmpty,
      );
      expect(backups, 0);
    });

    test('links matches, archives the rest, keeps names and history', () async {
      await openVersion6();

      final result = await migration.apply();

      expect(result.matched, 2);
      expect(result.archived, 2);
      expect(backups, 1);
      expect(await database.query('exercise_name', orderBy: 'id'), [
        {'id': 1, 'name': 'Squat', 'catalog_id': null, 'archived': 1},
        {'id': 2, 'name': 'push-ups', 'catalog_id': 'push-up', 'archived': 0},
        {
          'id': 3,
          'name': 'MUSCLE UP',
          'catalog_id': 'muscle-up',
          'archived': 0,
        },
        {'id': 4, 'name': 'Bench Press', 'catalog_id': null, 'archived': 1},
      ]);
      // Logged history and goals are untouched.
      expect(await logRows(database), [
        for (final (id, name) in _userRows)
          {'name': name, 'reps': 5, 'kgs': 60.0 + id},
      ]);
      expect((await database.query('goal')).single['exercise_id'], 2);
      expect(await migration.getResult(), result);
    });

    test('runs once', () async {
      await openVersion6();
      final first = await migration.apply();
      await database.update('exercise_name', {
        'catalog_id': null,
      }, where: 'id = 2');

      final second = await migration.apply();

      expect(second, first);
      expect(backups, 1);
      expect(
        (await database.query(
          'exercise_name',
          where: 'id = 2',
        )).single['catalog_id'],
        isNull,
      );
    });

    test('an unticked match is archived instead of linked', () async {
      await openVersion6();

      final result = await migration.apply(keepArchived: {3});

      expect(result.matched, 1);
      expect(result.archived, 3);
      final muscleUp = (await database.query(
        'exercise_name',
        where: 'id = 3',
      )).single;
      expect(muscleUp['catalog_id'], isNull);
      expect(muscleUp['archived'], 1);
    });

    test(
      'a failed backup writes nothing and leaves the mapping pending',
      () async {
        await openVersion6();
        final failing = CatalogMigrationRepository(
          database,
          catalogFromAsset(),
          backup: () async => throw StateError('Backup storage is unavailable'),
        );

        await expectLater(failing.apply(), throwsStateError);

        expect(await failing.isPending(), isTrue);
        expect(
          await database.query(
            'exercise_name',
            where: 'catalog_id IS NOT NULL OR archived = 1',
          ),
          isEmpty,
        );
      },
    );

    test('zero matches archives every exercise and still finishes', () async {
      await openVersion6();
      await database.update('exercise_name', {
        'name': 'Zzz 2',
      }, where: 'id = 2');
      await database.update('exercise_name', {
        'name': 'Zzz 3',
      }, where: 'id = 3');

      final result = await migration.apply();

      expect(result.matched, 0);
      expect(result.archived, 4);
      expect(await migration.isPending(), isFalse);
    });
  });
}
