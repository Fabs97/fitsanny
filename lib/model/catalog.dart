import 'dart:convert';

import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/utils/exercise_name_matching.dart';

/// The bundled upstream exercise list, held in memory.
class Catalog {
  Catalog(Iterable<CatalogExercise> exercises)
    : exercises = List.unmodifiable(exercises) {
    for (final exercise in this.exercises) {
      _byId[exercise.id] = exercise;
      _byMatchKey
          .putIfAbsent(exerciseMatchKey(exercise.name), () => [])
          .add(exercise);
      _searchKeys[exercise.id] = exerciseSearchKey(
        [exercise.name, ...exercise.muscles.map((m) => m.name)].join(' '),
      );
      _nameKeys[exercise.id] = exerciseSearchKey(exercise.name);
    }
  }

  /// Parses the content of `catalog.json`.
  factory Catalog.parse(String json) {
    final entries = jsonDecode(json) as List<dynamic>;
    return Catalog([
      for (final entry in entries)
        CatalogExercise.fromJson(entry as Map<String, dynamic>),
    ]);
  }

  /// Version of the upstream list that is bundled.
  static const String version = 'v2.2.4';

  final List<CatalogExercise> exercises;
  final Map<String, CatalogExercise> _byId = {};
  final Map<String, List<CatalogExercise>> _byMatchKey = {};
  final Map<String, String> _searchKeys = {};
  final Map<String, String> _nameKeys = {};

  CatalogExercise? byId(String id) => _byId[id];

  /// Entries whose name or muscles contain [query], ignoring case, spaces and
  /// punctuation. Name matches come first. An empty query returns everything.
  List<CatalogExercise> search(String query) {
    final key = exerciseSearchKey(query);
    if (key.isEmpty) return exercises;
    final byName = <CatalogExercise>[];
    final byMuscle = <CatalogExercise>[];
    for (final exercise in exercises) {
      if (_nameKeys[exercise.id]!.contains(key)) {
        byName.add(exercise);
      } else if (_searchKeys[exercise.id]!.contains(key)) {
        byMuscle.add(exercise);
      }
    }
    return [...byName, ...byMuscle];
  }

  /// The entry whose name equals [name] ignoring case, punctuation and
  /// plurals. Null when nothing matches or when several entries would.
  CatalogExercise? matchName(String name) {
    final matches = _byMatchKey[exerciseMatchKey(name)];
    if (matches == null || matches.length != 1) return null;
    return matches.single;
  }
}
