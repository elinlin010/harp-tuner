import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../utils/screen_shape.dart';

/// The one shell for Harpie's one-time notices (usage stats, the device
/// layout offer, the instrument question) and its microphone alert: theme
/// surface, 16px corners, 20/600 title, an optional message, an optional
/// [preview] above it or [controls] below it, one full-width main button in
/// `inTune` (tinted fill, 1px border; dimmed while [onPrimary] is null) and an
/// optional quiet text button under it, 44pt tall. An alert names its problem
/// with an [icon] in `sharp` on top, and centres its text under it.
/// [contentWidth] keeps a notice whose controls change equally wide.
///
/// On a phone held sideways its margins shrink and the [preview] moves beside
/// the text, so the buttons stay in view.
class NoticeDialog extends ConsumerWidget {
  final IconData? icon;
  final String title;
  final String? message;
  final Widget? preview;
  final Widget? controls;

  /// The content's width where the screen has room; null fits the text.
  final double? contentWidth;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const NoticeDialog({
    super.key,
    this.icon,
    required this.title,
    this.message,
    this.preview,
    this.controls,
    this.contentWidth,
    required this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(tunerThemeProvider);
    final short = isShortAndSideways(context);
    // Closer together where height is scarce.
    double gap(double normal) => short ? 10 : normal;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview != null && !short) ...[
          preview!,
          const SizedBox(height: 16),
        ],
        if (message != null) ...[
          Text(
            message!,
            textAlign: icon == null ? null : TextAlign.center,
            style: theme.sans(16, color: theme.textSecondary),
          ),
          SizedBox(height: gap(20)),
        ],
        if (controls != null) ...[
          controls!,
          SizedBox(height: gap(16)),
        ],
        _NoticeButton(
          label: primaryLabel,
          onTap: onPrimary,
          short: short,
          theme: theme,
        ),
        if (secondaryLabel != null) ...[
          SizedBox(height: short ? 0 : 4),
          Semantics(
            button: true,
            label: secondaryLabel,
            onTap: onSecondary,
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
    );

    return AlertDialog(
      scrollable: true,
      // Wide controls get more of a narrow phone.
      insetPadding: short
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
          : contentWidth == null
          ? null
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      iconPadding: short ? const EdgeInsets.fromLTRB(20, 14, 20, 6) : null,
      titlePadding: short
          ? EdgeInsets.fromLTRB(20, icon == null ? 14 : 0, 20, 0)
          : null,
      contentPadding: short ? const EdgeInsets.fromLTRB(20, 10, 20, 12) : null,
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: icon == null
          ? null
          : ExcludeSemantics(child: Icon(icon, size: 36, color: theme.sharp)),
      title: Text(
        title,
        style: theme.sans(20, weight: FontWeight.w600, color: theme.textPrimary),
      ),
      content: SizedBox(
        width: contentWidth,
        child: preview != null && short
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  preview!,
                  const SizedBox(width: 20),
                  Flexible(child: body),
                ],
              )
            : body,
      ),
    );
  }
}

/// A notice's full-width main button; null [onTap] dims it.
class _NoticeButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool short;
  final TunerThemeData theme;

  const _NoticeButton({
    required this.label,
    required this.onTap,
    required this.short,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Container(
            padding: EdgeInsets.symmetric(
              vertical: short ? 12 : 16,
              horizontal: 12,
            ),
            decoration: BoxDecoration(
              color: theme.inTune.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: theme.inTune.withValues(alpha: 0.45), width: 1),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style:
                  theme.sans(16, weight: FontWeight.w700, color: theme.inTune),
            ),
          ),
        ),
      ),
    );
  }
}
