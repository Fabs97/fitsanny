part of 'catalog_migration_cubit.dart';

sealed class CatalogMigrationState extends Equatable {
  const CatalogMigrationState();

  @override
  List<Object?> get props => const [];
}

/// Asking the database whether the review is needed.
class CatalogMigrationChecking extends CatalogMigrationState {
  const CatalogMigrationChecking();
}

/// No review needed: go on to the app.
class CatalogMigrationNotNeeded extends CatalogMigrationState {
  const CatalogMigrationNotNeeded();
}

/// The review: what would be matched, and what the user unticked.
class CatalogMigrationProposed extends CatalogMigrationState {
  const CatalogMigrationProposed({
    required this.proposal,
    required this.catalogCount,
    this.keepArchived = const {},
    this.reviewing = false,
    this.failed = false,
  });

  final CatalogMigrationProposal proposal;

  /// Number of exercises in the bundled list.
  final int catalogCount;

  /// Ids of matched exercises the user unticked.
  final Set<int> keepArchived;

  /// True on the list of matches, false on the summary.
  final bool reviewing;

  /// The last confirm did not finish. Nothing was changed.
  final bool failed;

  int get matchedCount => proposal.matches.length - keepArchived.length;

  int get archivedCount => proposal.unmatched.length + keepArchived.length;

  CatalogMigrationProposed copyWith({
    Set<int>? keepArchived,
    bool? reviewing,
    bool? failed,
  }) => CatalogMigrationProposed(
    proposal: proposal,
    catalogCount: catalogCount,
    keepArchived: keepArchived ?? this.keepArchived,
    reviewing: reviewing ?? this.reviewing,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [
    proposal,
    catalogCount,
    keepArchived,
    reviewing,
    failed,
  ];
}

class CatalogMigrationWorking extends CatalogMigrationState {
  const CatalogMigrationWorking({required this.proposed});

  /// The review this run started from. Confirm leaves with nothing changed
  /// if the run fails, and the screen returns to it.
  final CatalogMigrationProposed proposed;

  @override
  List<Object?> get props => [proposed];
}

class CatalogMigrationDone extends CatalogMigrationState {
  const CatalogMigrationDone(this.result);

  final CatalogMigrationResult result;

  @override
  List<Object?> get props => [result];
}
