import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/theme.dart';
import 'package:fitsanny/utils/licences.dart';
import 'package:flutter/material.dart';

/// Both third-party licences. Scrolls; the Close button stays in view.
class LicencesDialog extends StatelessWidget {
  const LicencesDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => const LicencesDialog(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.licences),
      content: SizedBox(
        width: double.maxFinite,
        child: Semantics(
          label: l10n.licencesRegion,
          container: true,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LicenceSection(
                  heading: l10n.licenceSection1,
                  copyright: exercisesCopyright,
                ),
                const SizedBox(height: AppSpacing.lg),
                _LicenceSection(
                  heading: l10n.licenceSection2,
                  copyright: equipmentCopyright,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            minimumSize: const Size(64, 48),
          ),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

class _LicenceSection extends StatelessWidget {
  const _LicenceSection({required this.heading, required this.copyright});

  final String heading;
  final String copyright;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            heading,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(copyright, style: small),
        const SizedBox(height: AppSpacing.sm),
        Text(mitLicenceTitle, style: small),
        for (final paragraph in mitLicenceParagraphs) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(paragraph, style: small),
        ],
      ],
    );
  }
}
