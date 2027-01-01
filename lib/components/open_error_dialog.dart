import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Shown when an exercise could not be opened, every time it fails.
///
/// Two variants: a failed download, and no connection (offline and the
/// exercise is not cached). Close is on the left, Retry on the right with
/// initial focus. Returns true for Retry; Close, the barrier and Back return
/// false.
class OpenErrorDialog extends StatelessWidget {
  const OpenErrorDialog({super.key, required this.noConnection});

  final bool noConnection;

  static Future<bool> show(
    BuildContext context, {
    required bool noConnection,
  }) async {
    final retry = await showDialog<bool>(
      context: context,
      builder: (_) => OpenErrorDialog(noConnection: noConnection),
    );
    return retry ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(
        noConnection ? Icons.wifi_off : Icons.error_outline,
        color: noConnection ? colors.secondary : colors.error,
      ),
      title: Text(noConnection ? l10n.noConnectionTitle : l10n.openFailedTitle),
      content: Text(noConnection ? l10n.noConnectionBody : l10n.openFailedBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          child: Text(l10n.close),
        ),
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          child: Text(
            l10n.retry,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
