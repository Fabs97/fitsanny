import 'package:fitsanny/model/catalog.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:flutter/services.dart';

/// Reads the bundled upstream exercise list. No network needed.
class CatalogRepository {
  CatalogRepository({Future<String> Function()? loader})
    : _loader = loader ?? (() => rootBundle.loadString(assetPath));

  static const String assetPath = 'assets/catalog/catalog.json';

  final Future<String> Function() _loader;
  Future<Catalog>? _catalog;

  /// Loads and parses the list once. A failed load is retried on next call.
  Future<Catalog> load() {
    return _catalog ??= _loader().then(Catalog.parse).catchError((
      Object error,
    ) {
      _catalog = null;
      throw error;
    });
  }

  Future<List<CatalogExercise>> list() async => (await load()).exercises;

  /// Ignores case, spaces and punctuation; also matches muscle names.
  Future<List<CatalogExercise>> search(String query) async =>
      (await load()).search(query);

  Future<CatalogExercise?> getById(String id) async => (await load()).byId(id);
}
