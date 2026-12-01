import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme_provider.dart';

/// The one-time "help us make Harpie better" notice shown on first launch.
/// Returns true when the user picks "Go to Settings"; false or null (the
/// main button, tapping outside, back gesture) all mean keep stats on.
///
/// Dialog shell as in the feedback dialog (`feedback_dialog.dart`): theme
/// surface, 16px corners, 20/600 title. The main button is the
/// [MicAlertBanner] action button (full width, tinted fill, 1px border) in
/// `inTune` instead of `sharp`; "Go to Settings" is a quiet text button under
/// it, 44pt tall.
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
    void close(bool goToSettings) => Navigator.of(context).pop(goToSettings);

    return AlertDialog(
      scrollable: true,
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        l10n.usageStatsNoticeTitle,
        style: theme.sans(20, weight: FontWeight.w600, color: theme.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.usageStatsNoticeMsg,
            style: theme.sans(16, color: theme.textSecondary),
          ),
          const SizedBox(height: 20),
          Semantics(
            button: true,
            label: l10n.usageStatsNoticeKeepBtn,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => close(false),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.inTune.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: theme.inTune.withValues(alpha: 0.45), width: 1),
                ),
                child: Text(
                  l10n.usageStatsNoticeKeepBtn,
                  textAlign: TextAlign.center,
                  style: theme.sans(16,
                      weight: FontWeight.w700, color: theme.inTune),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            button: true,
            label: l10n.usageStatsNoticeSettingsBtn,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => close(true),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  child: Text(
                    l10n.usageStatsNoticeSettingsBtn,
                    textAlign: TextAlign.center,
                    style: theme.sans(15, color: theme.textSecondary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
