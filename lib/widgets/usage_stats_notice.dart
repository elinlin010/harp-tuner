import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'notice_dialog.dart';

/// The one-time "help us make Harpie better" notice shown on first launch.
/// Returns true when the user picks "Go to Settings"; false or null (the
/// main button, tapping outside, back gesture) all mean keep stats on.
///
/// Uses the shared [NoticeDialog] shell; "Go to Settings" is its quiet
/// secondary button.
Future<bool?> showUsageStatsNotice(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        void close(bool goToSettings) =>
            Navigator.of(context).pop(goToSettings);
        return NoticeDialog(
          title: l10n.usageStatsNoticeTitle,
          message: l10n.usageStatsNoticeMsg,
          primaryLabel: l10n.usageStatsNoticeKeepBtn,
          onPrimary: () => close(false),
          secondaryLabel: l10n.usageStatsNoticeSettingsBtn,
          onSecondary: () => close(true),
        );
      },
    );
