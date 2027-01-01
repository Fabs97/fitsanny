import 'package:fitsanny/bloc/catalog_migration/catalog_migration_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shows the one-time exercise review on the first launch of this version,
/// before the app can be used. Everything else shows [child].
class CatalogMigrationGate extends StatelessWidget {
  const CatalogMigrationGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogMigrationCubit, CatalogMigrationState>(
      builder: (context, state) => switch (state) {
        CatalogMigrationNotNeeded() => child,
        CatalogMigrationChecking() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        _ => const CatalogMigrationPage(),
      },
    );
  }
}

/// The review of how the user's exercises map to the bundled exercise list.
/// Matched rows come with a checkbox; the rest stay under Archived.
class CatalogMigrationPage extends StatelessWidget {
  const CatalogMigrationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogMigrationCubit, CatalogMigrationState>(
      builder: (context, state) {
        final cubit = context.read<CatalogMigrationCubit>();
        return switch (state) {
          CatalogMigrationProposed(reviewing: true) => PopScope(
            // Back leaves the review, not the app.
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) cubit.closeReview();
            },
            child: _ReviewView(state: state),
          ),
          CatalogMigrationProposed() => _IntroView(proposed: state),
          CatalogMigrationWorking(:final proposed) => _IntroView(
            proposed: proposed,
            working: true,
          ),
          CatalogMigrationDone(:final result) => _DoneView(
            matched: result.matched,
            archived: result.archived,
          ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

/// Max width of the content, as on the exercise view.
class _Frame extends StatelessWidget {
  const _Frame({required this.body, required this.action});

  final Widget body;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: body,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: action,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({required this.proposed, this.working = false});

  final CatalogMigrationProposed proposed;
  final bool working;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cubit = context.read<CatalogMigrationCubit>();
    final total = proposed.proposal.total;
    return _Frame(
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.migTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.migLeadList(proposed.catalogCount)} '
            '${l10n.migLeadCompared(total)}',
            style: theme.textTheme.bodyLarge,
          ),
          if (proposed.failed) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Card(
                color: colors.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.migError,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.migErrorBody,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _SummaryCard(
            count: proposed.matchedCount,
            label: l10n.migMatched,
            body: l10n.migMatchedBody,
            tinted: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryCard(
            count: proposed.archivedCount,
            label: l10n.migArchived,
            body: l10n.migArchivedBody,
          ),
          if (proposed.proposal.matches.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: working ? null : cubit.openReview,
                child: Text(l10n.migReview(proposed.proposal.matches.length)),
              ),
            ),
        ],
      ),
      action: FilledButton(
        onPressed: working ? null : cubit.confirm,
        child: working
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(l10n.migWorking),
                ],
              )
            : Text(proposed.failed ? l10n.migTryAgain : l10n.migConfirm),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.count,
    required this.label,
    required this.body,
    this.tinted = false,
  });

  final int count;
  final String label;
  final String body;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      color: tinted ? colors.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Semantics(
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$count',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(body),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewView extends StatelessWidget {
  const _ReviewView({required this.state});

  final CatalogMigrationProposed state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cubit = context.read<CatalogMigrationCubit>();
    return _Frame(
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              l10n.migCount(state.matchedCount, state.archivedCount),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.migReviewHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final match in state.proposal.matches)
            CheckboxListTile(
              key: ValueKey('match-${match.exercise.id}'),
              value: !state.keepArchived.contains(match.exercise.id),
              onChanged: (_) => cubit.toggle(match.exercise.id),
              title: Text(match.exercise.name),
              subtitle: Text(l10n.migMatchedTo(match.catalog.name)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
        ],
      ),
      action: FilledButton(
        onPressed: cubit.closeReview,
        child: Text(l10n.migDone),
      ),
    );
  }
}

class _DoneView extends StatelessWidget {
  const _DoneView({required this.matched, required this.archived});

  final int matched;
  final int archived;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return _Frame(
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              l10n.migAllSet,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.migAllSetBody(matched, archived),
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
      action: FilledButton(
        onPressed: context.read<CatalogMigrationCubit>().finish,
        child: Text(l10n.migContinue),
      ),
    );
  }
}
