import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme_provider.dart';

/// The one-time "usage stats are on" notice shown on first launch. Returns
/// true when the user picks "Go to Settings"; false or null (tapped outside,
/// back gesture) both mean keep them on.
///
/// Same dialog shell as the feedback dialog (`feedback_dialog.dart`): theme
/// surface, 16px corners, 20/600 title, text-only actions with the primary
/// one bold in `inTune`.
Future<bool?> showUsageStatsNotice(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (_) => const _UsageStatsNotice(),
    );

class _UsageStatsNotice extends ConsumerWidget {
  const _UsageStatsNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = ref.watch(tunerThemeProvider);

    return AlertDialog(
      scrollable: true,
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        l10n.usageStatsNoticeTitle,
        style: theme.sans(20, weight: FontWeight.w600, color: theme.textPrimary),
      ),
      content: Text(
        l10n.usageStatsNoticeMsg,
        style: theme.sans(16, color: theme.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            l10n.usageStatsNoticeKeepBtn,
            style: theme.sans(15, color: theme.textSecondary),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            l10n.usageStatsNoticeSettingsBtn,
            style: theme.sans(15, weight: FontWeight.w700, color: theme.inTune),
          ),
        ),
      ],
    );
  }
}
