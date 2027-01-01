import 'dart:io';

import 'package:fitsanny/model/catalog.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/utils/exercise_name_matching.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogExercise _entry(
  String id,
  String name, [
  List<String> muscles = const [],
]) => CatalogExercise(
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
  group('bundled catalog.json', () {
    late Catalog catalog;

    setUpAll(() async {
      catalog = Catalog.parse(
        await File(CatalogRepository.assetPath).readAsString(),
      );
    });

    test('has the 682 entries of upstream v2.2.4 with unique ids', () {
      expect(catalog.exercises, hasLength(682));
      expect({for (final e in catalog.exercises) e.id}, hasLength(682));
      expect(Catalog.version, 'v2.2.4');
    });

    test('parses every field of an entry', () {
      final squat = catalog.byId('bodyweight-squat')!;

      expect(squat.name, 'Bodyweight Squat');
      expect(
        squat.muscles.first,
        const CatalogMuscle(name: 'Quads', share: 1.0),
      );
      expect(squat.muscles.map((m) => m.name), [
        'Quads',
        'Glutes',
        'Adductors',
        'Hamstrings',
      ]);
      expect(
        squat.mistakes.first,
        const CatalogMistake(
          id: 'knees',
          label: 'Knees cave in',
          region: 'knees',
        ),
      );
      expect(squat.frames, 120);
      expect(squat.fps, 30);
      expect(squat.set, 'a_squat');
      expect(squat.primaryMuscle?.name, 'Quads');
    });

    test('no two entries share a match key', () {
      final keys = [
        for (final e in catalog.exercises) exerciseMatchKey(e.name),
      ];
      expect(keys.toSet(), hasLength(keys.length));
    });
  });

  group('exerciseMatchKey', () {
    test('ignores case', () {
      expect(exerciseMatchKey('PULL UP'), exerciseMatchKey('pull up'));
    });

    test('ignores punctuation', () {
      expect(exerciseMatchKey('Pull-Up'), exerciseMatchKey('Pull Up'));
      expect(
        exerciseMatchKey('Farmer\'s  Walk!'),
        exerciseMatchKey('Farmers Walk'),
      );
      expect(
        exerciseMatchKey('World’s Greatest Stretch'),
        exerciseMatchKey("World's greatest stretch"),
      );
    });

    test('ignores plurals', () {
      expect(exerciseMatchKey('Push-Ups'), exerciseMatchKey('Push Up'));
      expect(exerciseMatchKey('Lunges'), exerciseMatchKey('Lunge'));
      expect(exerciseMatchKey('Crunches'), exerciseMatchKey('Crunch'));
      expect(
        exerciseMatchKey('Bodyweight Flies'),
        exerciseMatchKey('Bodyweight Fly'),
      );
    });

    test('keeps words that only end in s', () {
      expect(exerciseMatchKey('Bench Press'), 'bench press');
      expect(exerciseMatchKey('Hip Abduction'), 'hip abduction');
    });

    test('does not treat different words as equal', () {
      expect(
        exerciseMatchKey('Bench Press'),
        isNot(exerciseMatchKey('Bench Pres')),
      );
      expect(exerciseMatchKey('Pushup'), isNot(exerciseMatchKey('Push Up')));
    });
  });

  group('Catalog.matchName', () {
    final catalog = Catalog([
      _entry('push-up', 'Push Up'),
      _entry('walking-lunge', 'Walking Lunges'),
      _entry('a-twin', 'Twin Curl'),
      _entry('b-twin', 'Twin Curls'),
    ]);

    test('matches case, punctuation and plural variants', () {
      expect(catalog.matchName('push-ups')?.id, 'push-up');
      expect(catalog.matchName('PUSH UP')?.id, 'push-up');
      expect(catalog.matchName('Walking Lunge')?.id, 'walking-lunge');
    });

    test('no match for a name the catalog does not have', () {
      expect(catalog.matchName('Squat'), isNull);
      expect(catalog.matchName(''), isNull);
      expect(catalog.matchName('Push Up With Clap'), isNull);
    });

    test('no match when two entries would fit', () {
      expect(catalog.matchName('Twin Curl'), isNull);
    });
  });

  group('Catalog.search', () {
    final catalog = Catalog([
      _entry('barbell-row', 'Barbell Row', ['Lats']),
      _entry('pull-up', 'Pull-Up', ['Lats', 'Biceps']),
      _entry('curl', 'Bicep Curl', ['Biceps']),
    ]);

    List<String> ids(String query) => [
      for (final e in catalog.search(query)) e.id,
    ];

    test('ignores case, spaces and punctuation', () {
      expect(ids('PULL UP'), ['pull-up']);
      expect(ids('pullup'), ['pull-up']);
      expect(ids('  bar bell-row '), ['barbell-row']);
    });

    test('also matches muscle names, after name matches', () {
      expect(ids('biceps'), ['pull-up', 'curl']);
      expect(ids('bicep'), ['curl', 'pull-up']);
    });

    test('empty query returns everything, no match returns nothing', () {
      expect(ids(''), ['barbell-row', 'pull-up', 'curl']);
      expect(ids('zzz'), isEmpty);
    });
  });

  group('CatalogRepository', () {
    test('lists, searches and gets by id from the bundled asset', () async {
      final repository = CatalogRepository(
        loader: () => File(CatalogRepository.assetPath).readAsString(),
      );

      expect(await repository.list(), hasLength(682));
      expect((await repository.getById('push-up'))?.name, 'Push Up');
      expect(await repository.getById('nope'), isNull);
      expect(
        (await repository.search('push up')).map((e) => e.id),
        contains('push-up'),
      );
    });

    test('loads once and retries after a failed load', () async {
      var calls = 0;
      final repository = CatalogRepository(
        loader: () async {
          calls++;
          if (calls == 1) throw StateError('no asset');
          return '[]';
        },
      );

      await expectLater(repository.list(), throwsStateError);
      expect(await repository.list(), isEmpty);
      expect(await repository.list(), isEmpty);
      expect(calls, 2);
    });
  });
}
