import 'package:equatable/equatable.dart';
import 'package:fitsanny/repositories/catalog_migration_repository.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'catalog_migration_state.dart';

/// The one-time review of how the user's exercises map to the bundled list.
///
/// UI -> this cubit -> [CatalogMigrationRepository] -> database. Nothing is
/// written until [confirm]; logged history is never renamed or deleted.
class CatalogMigrationCubit extends Cubit<CatalogMigrationState> {
  CatalogMigrationCubit(this._repository, this._catalog)
    : super(const CatalogMigrationChecking());

  final CatalogMigrationRepository _repository;
  final CatalogRepository _catalog;

  /// Decides whether the review screen is needed. It is not when the mapping
  /// already ran, or when there is nothing to map.
  Future<void> check() async {
    try {
      if (!await _repository.isPending()) {
        emit(const CatalogMigrationNotNeeded());
        return;
      }
      final proposal = await _repository.propose();
      if (proposal.total == 0) {
        // Nothing to review: just mark the mapping done.
        await _repository.apply();
        emit(const CatalogMigrationNotNeeded());
        return;
      }
      emit(
        CatalogMigrationProposed(
          proposal: proposal,
          catalogCount: (await _catalog.list()).length,
        ),
      );
    } catch (e) {
      // Do not block the app. The check runs again on the next launch.
      debugPrint('Exercise mapping check failed: $e');
      emit(const CatalogMigrationNotNeeded());
    }
  }

  CatalogMigrationProposed? get _proposed {
    final current = state;
    return current is CatalogMigrationProposed ? current : null;
  }

  void openReview() {
    final current = _proposed;
    if (current != null) emit(current.copyWith(reviewing: true));
  }

  void closeReview() {
    final current = _proposed;
    if (current != null) emit(current.copyWith(reviewing: false));
  }

  /// Ticks or unticks a match. An unticked exercise is kept under Archived.
  void toggle(int exerciseId) {
    final current = _proposed;
    if (current == null) return;
    final keep = {...current.keepArchived};
    if (!keep.remove(exerciseId)) keep.add(exerciseId);
    emit(current.copyWith(keepArchived: keep));
  }

  /// Backs up, then links the ticked matches and archives the rest, in one
  /// transaction. On failure nothing changed and the screen offers Try again.
  Future<void> confirm() async {
    final current = _proposed;
    if (current == null) return;
    emit(CatalogMigrationWorking(proposed: current));
    try {
      final result = await _repository.apply(
        keepArchived: current.keepArchived,
      );
      emit(CatalogMigrationDone(result));
    } catch (e) {
      debugPrint('Exercise mapping failed: $e');
      emit(current.copyWith(reviewing: false, failed: true));
    }
  }

  /// Leaves the "All set" screen for the app.
  void finish() => emit(const CatalogMigrationNotNeeded());
}
