import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The one alert card for microphone problems, shown under Start Tuning.
///
/// Every mic alert has the same shape so users learn it once:
///   - an [icon] that names the problem (mic off, a call, …),
///   - a [title] saying what happened,
///   - a [message] saying how to fix it, naming the button below,
///   - one full-width [actionLabel] button that does the fix.
///
/// It stays until the problem is fixed (the action, or a successful start,
/// clears it), so there's no dismiss gesture to compete with the button.
class MicAlertBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final TunerThemeData theme;

  const MicAlertBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: theme.sharp.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: theme.sharp.withValues(alpha: 0.35), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and message are read as one announcement; the button is
          // its own focus stop.
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: ExcludeSemantics(
                        child: Icon(icon, size: 20, color: theme.sharp),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.sans(16,
                            weight: FontWeight.w700, color: theme.sharp),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.sans(16,
                      color: theme.sharp.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            label: actionLabel,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: theme.sharp.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: theme.sharp.withValues(alpha: 0.45), width: 1),
                ),
                child: Text(
                  actionLabel,
                  textAlign: TextAlign.center,
                  style: theme.sans(16,
                      weight: FontWeight.w700, color: theme.sharp),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
