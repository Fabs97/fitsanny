import 'dart:convert';
import 'dart:io';

import 'package:fitsanny/bloc/catalog_migration/catalog_migration_cubit.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/migration/catalog_migration_page.dart';
import 'package:fitsanny/repositories/catalog_migration_repository.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

// "push-ups" and "MUSCLE UP" match the list below; the others do not.
const _userRows = [
  (1, 'Squat'),
  (2, 'push-ups'),
  (3, 'MUSCLE UP'),
  (4, 'Bench Press'),
];

final _catalogJson = jsonEncode([
  for (final (id, name) in [('push-up', 'Push Up'), ('muscle-up', 'Muscle Up')])
    {
      'id': id,
      'name': name,
      'muscles': [
        {'name': 'Chest', 'share': 1.0},
      ],
      'mistakes': [],
      'frames': 60,
      'fps': 30,
      'set': 'a_set',
    },
]);

void main() {
  late Directory directory;
  late Database db;
  late CatalogMigrationCubit cubit;
  var backupFails = false;
  var backups = 0;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    backupFails = false;
    backups = 0;
  });

  tearDown(() async {
    await cubit.close();
    await db.close();
    await directory.delete(recursive: true);
  });

  /// A version 6 database with [_userRows], each logged once and one goal,
  /// upgraded to the current version. Nothing is mapped yet.
  Future<void> openUserDatabase() async {
    directory = await Directory.systemTemp.createTemp('fitsanny_migration_ui');
    final path = join(directory.path, 'fitsanny.db');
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
    db = await openDatabase(
      path,
      version: DatabaseCubit.version,
      onUpgrade: upgradeDatabase,
    );
    final catalog = CatalogRepository(loader: () async => _catalogJson);
    cubit = CatalogMigrationCubit(
      CatalogMigrationRepository(
        db,
        catalog,
        backup: () async {
          backups++;
          if (backupFails) throw StateError('Backup storage is unavailable');
        },
      ),
      catalog,
    );
    await cubit.check();
  }

  Future<List<Map<String, Object?>>> loggedHistory() => db.rawQuery(
    'SELECT en.id, en.name, s.reps, s.kgs FROM sets s '
    'JOIN exercise e ON e.id = s.exercise_id '
    'JOIN exercise_name en ON en.id = e.exercise_name_id ORDER BY en.id',
  );

  Future<Map<int, (String?, int)>> links() async => {
    for (final row in await db.query('exercise_name'))
      row['id'] as int: (row['catalog_id'] as String?, row['archived'] as int),
  };

  Future<void> pumpGate(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<CatalogMigrationCubit>.value(
        value: cubit,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CatalogMigrationGate(
            child: Scaffold(body: Text('the app')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The database works on real time, so wait for it outside the fake clock.
  Future<void> untilSettled(
    WidgetTester tester,
    bool Function(CatalogMigrationState state) done,
  ) async {
    for (var i = 0; i < 200 && !done(cubit.state); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await tester.pump();
    expect(done(cubit.state), isTrue);
  }

  testWidgets('confirming matches the ticked rows and keeps every logged set', (
    tester,
  ) async {
    await tester.runAsync(openUserDatabase);
    final before = (await tester.runAsync(loggedHistory))!;
    await pumpGate(tester);

    // The review comes first; the app is not reachable.
    expect(find.text('Your exercises'), findsOneWidget);
    expect(find.text('the app'), findsNothing);
    expect(
      find.textContaining('We compared your 4 exercises with it.'),
      findsOneWidget,
    );
    expect(find.text('matched to the exercise list'), findsOneWidget);
    expect(find.text('kept under Archived'), findsOneWidget);

    await tester.tap(find.text('Review the 2 matches'));
    await tester.pumpAndSettle();
    expect(find.text('2 matched, 2 kept under Archived'), findsOneWidget);
    expect(find.text('push-ups'), findsOneWidget);
    expect(find.text('Matched to: Push Up'), findsOneWidget);
    expect(find.text('Matched to: Muscle Up'), findsOneWidget);

    // Unticking a match sends that exercise to Archived.
    await tester.tap(find.text('MUSCLE UP'));
    await tester.pumpAndSettle();
    expect(find.text('1 matched, 3 kept under Archived'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm'), findsOneWidget);

    // Nothing has been written yet.
    expect((await tester.runAsync(links))!.values, everyElement((null, 0)));

    await tester.tap(find.text('Confirm'));
    await tester.pump();
    await untilSettled(tester, (state) => state is CatalogMigrationDone);
    await tester.pumpAndSettle();

    expect(find.text('Your exercises are updated'), findsOneWidget);
    expect(
      find.text(
        'Matched to the exercise list: 1. Kept under Archived: 3. '
        'Your logs look the same as before.',
      ),
      findsOneWidget,
    );
    expect(backups, 1);

    // The matched exercise is linked; the others are archived; history,
    // names, ids and the goal are untouched.
    expect((await tester.runAsync(links))!, {
      1: (null, 1),
      2: ('push-up', 0),
      3: (null, 1),
      4: (null, 1),
    });
    expect((await tester.runAsync(loggedHistory))!, before);
    expect(
      (await tester.runAsync(() => db.query('goal')))!.single['exercise_id'],
      2,
    );
    expect(
      (await tester.runAsync(
        () => db.query('exercise_name', orderBy: 'id'),
      ))!.map((row) => row['name']),
      [for (final (_, name) in _userRows) name],
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Your exercises'), findsNothing);
  });

  testWidgets('a failed update changes nothing and offers Try again', (
    tester,
  ) async {
    await tester.runAsync(openUserDatabase);
    final before = (await tester.runAsync(loggedHistory))!;
    backupFails = true;
    await pumpGate(tester);

    await tester.tap(find.text('Confirm'));
    await tester.pump();
    await untilSettled(
      tester,
      (state) => state is CatalogMigrationProposed && state.failed,
    );
    await tester.pumpAndSettle();

    expect(find.text('We couldn’t finish updating'), findsOneWidget);
    expect(
      find.text(
        'Your exercises are exactly as they were. Try again when you’re ready.',
      ),
      findsOneWidget,
    );
    expect((await tester.runAsync(links))!.values, everyElement((null, 0)));
    expect((await tester.runAsync(loggedHistory))!, before);
    expect(find.text('the app'), findsNothing);

    backupFails = false;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await untilSettled(tester, (state) => state is CatalogMigrationDone);
    await tester.pumpAndSettle();

    expect(find.text('Your exercises are updated'), findsOneWidget);
    expect((await tester.runAsync(loggedHistory))!, before);
  });

  testWidgets('the review is not shown again once the mapping ran', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await openUserDatabase();
      await cubit.confirm();
      await cubit.check();
    });
    await pumpGate(tester);

    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Your exercises'), findsNothing);
  });
}
