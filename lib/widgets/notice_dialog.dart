import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/theme_provider.dart';

/// The one shell for Harpie's one-time notices (usage stats, the device
/// layout offer): theme surface, 16px corners, 20/600 title, a message, an
/// optional [preview], one full-width main button (the [MicAlertBanner]
/// action button in `inTune`: tinted fill, 1px border) and an optional quiet
/// text button under it, 44pt tall.
class NoticeDialog extends ConsumerWidget {
  final String title;
  final String message;
  final Widget? preview;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const NoticeDialog({
    super.key,
    required this.title,
    required this.message,
    this.preview,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(tunerThemeProvider);

    return AlertDialog(
      scrollable: true,
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        style: theme.sans(20, weight: FontWeight.w600, color: theme.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (preview != null) ...[
            preview!,
            const SizedBox(height: 16),
          ],
          Text(
            message,
            style: theme.sans(16, color: theme.textSecondary),
          ),
          const SizedBox(height: 20),
          Semantics(
            button: true,
            label: primaryLabel,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPrimary,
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
                  primaryLabel,
                  textAlign: TextAlign.center,
                  style: theme.sans(16,
                      weight: FontWeight.w700, color: theme.inTune),
                ),
              ),
            ),
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: 4),
            Semantics(
              button: true,
              label: secondaryLabel,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSecondary,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    child: Text(
                      secondaryLabel!,
                      textAlign: TextAlign.center,
                      style: theme.sans(15, color: theme.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
