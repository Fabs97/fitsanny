import 'package:equatable/equatable.dart';
import 'package:fitsanny/bloc/database/backup_or_throw.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/model/catalog.dart';
import 'package:fitsanny/model/catalog_exercise.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:fitsanny/utils/database_constants.dart';
import 'package:sqflite/sqflite.dart';

/// A user exercise that the catalog has a name match for.
class CatalogMatch extends Equatable {
  const CatalogMatch({required this.exercise, required this.catalog});

  final ExerciseName exercise;
  final CatalogExercise catalog;

  @override
  List<Object?> get props => [exercise, catalog];
}

/// What the one-time mapping would do, before anything is written.
class CatalogMigrationProposal extends Equatable {
  const CatalogMigrationProposal({
    required this.matches,
    required this.unmatched,
  });

  /// Exercises that will be linked to the catalog.
  final List<CatalogMatch> matches;

  /// Exercises that stay the user's own and are listed under Archived.
  final List<ExerciseName> unmatched;

  int get total => matches.length + unmatched.length;

  @override
  List<Object?> get props => [matches, unmatched];
}

/// The recorded outcome of the one-time mapping.
class CatalogMigrationResult extends Equatable {
  const CatalogMigrationResult({
    required this.matched,
    required this.archived,
    required this.catalogVersion,
  });

  final int matched;
  final int archived;
  final String catalogVersion;

  @override
  List<Object?> get props => [matched, archived, catalogVersion];
}

/// Maps the user's existing exercises to the bundled catalog, once.
///
/// Matching is name equality ignoring case, punctuation and plurals. Matched
/// exercises get a `catalog_id`; the rest are marked archived. Names, rows and
/// logged history are never renamed, merged or deleted.
class CatalogMigrationRepository {
  CatalogMigrationRepository(
    Database database,
    CatalogRepository catalogRepository, {
    required Future<void> Function() backup,
  }) : _database = database,
       _catalogRepository = catalogRepository,
       _backup = backup;

  /// Backs up with the app's usual backup service.
  factory CatalogMigrationRepository.withBackup(
    Database database,
    CatalogRepository catalogRepository, {
    required FileService fileService,
    required DatabaseCubit databaseCubit,
  }) => CatalogMigrationRepository(
    database,
    catalogRepository,
    backup: () => backupOrThrow(fileService, databaseCubit),
  );

  final Database _database;
  final CatalogRepository _catalogRepository;
  final Future<void> Function() _backup;

  static final String _exerciseNameTable = getDatabaseTable(
    DatabaseTablesEnum.exerciseName,
  );
  static final String _statusTable = getDatabaseTable(
    DatabaseTablesEnum.catalogMigration,
  );

  /// The recorded result, or null while the mapping is still pending.
  Future<CatalogMigrationResult?> getResult() async {
    final rows = await _database.query(_statusTable, where: 'id = 1');
    if (rows.isEmpty) return null;
    final row = rows.single;
    return CatalogMigrationResult(
      matched: row['matched'] as int,
      archived: row['archived'] as int,
      catalogVersion: row['catalog_version'] as String,
    );
  }

  Future<bool> isPending() async => await getResult() == null;

  /// Compares the user's exercises with the catalog. Writes nothing.
  Future<CatalogMigrationProposal> propose() async {
    final catalog = await _catalogRepository.load();
    return _propose(_database, catalog);
  }

  static Future<CatalogMigrationProposal> _propose(
    DatabaseExecutor executor,
    Catalog catalog,
  ) async {
    final rows = await executor.query(
      _exerciseNameTable,
      where: 'catalog_id IS NULL AND archived = 0',
      orderBy: 'id',
    );
    final matches = <CatalogMatch>[];
    final unmatched = <ExerciseName>[];
    for (final row in rows) {
      final exercise = ExerciseName.fromMap(row);
      final entry = catalog.matchName(exercise.name);
      if (entry == null) {
        unmatched.add(exercise);
      } else {
        matches.add(CatalogMatch(exercise: exercise, catalog: entry));
      }
    }
    return CatalogMigrationProposal(matches: matches, unmatched: unmatched);
  }

  /// Runs the mapping once. Exercises in [keepArchived] are not linked even
  /// if they match (the user unticked them). Does nothing if it already ran.
  ///
  /// Backs up first; if the backup fails nothing is written and the error is
  /// thrown, so the mapping stays pending. All changes and the done marker are
  /// written in one transaction.
  Future<CatalogMigrationResult> apply({
    Set<int> keepArchived = const {},
  }) async {
    final done = await getResult();
    if (done != null) return done;

    final catalog = await _catalogRepository.load();
    final proposal = await _propose(_database, catalog);
    final links = [
      for (final match in proposal.matches)
        if (!keepArchived.contains(match.exercise.id)) match,
    ];
    final archivedIds = [
      for (final exercise in proposal.unmatched) exercise.id,
      for (final match in proposal.matches)
        if (keepArchived.contains(match.exercise.id)) match.exercise.id,
    ];

    if (proposal.total > 0) await _backup();

    final result = CatalogMigrationResult(
      matched: links.length,
      archived: archivedIds.length,
      catalogVersion: Catalog.version,
    );
    await _database.transaction((txn) async {
      for (final match in links) {
        await txn.update(
          _exerciseNameTable,
          {'catalog_id': match.catalog.id},
          where: 'id = ?',
          whereArgs: [match.exercise.id],
        );
      }
      for (final id in archivedIds) {
        await txn.update(
          _exerciseNameTable,
          {'archived': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      // A plain insert: a second run fails here and rolls everything back.
      await txn.insert(_statusTable, {
        'id': 1,
        'catalog_version': result.catalogVersion,
        'matched': result.matched,
        'archived': result.archived,
        'completed_at': DateTime.now().toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.fail);
    });
    return result;
  }
}
