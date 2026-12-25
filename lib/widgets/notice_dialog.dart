import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';

/// One answer in a [NoticeDialog] that asks a question.
class NoticeChoice {
  final String label;
  final VoidCallback onTap;

  const NoticeChoice({required this.label, required this.onTap});
}

/// The one shell for Harpie's one-time notices (usage stats, the device
/// layout offer, the instrument question) and its microphone alert: theme
/// surface, 16px corners, 20/600 title, a message, an optional [preview] above
/// it or [controls] below it, one full-width main button in `inTune` (tinted
/// fill, 1px border) and an optional quiet text button under it, 44pt tall. An
/// alert names its problem with an [icon] in `sharp` on top, and centres its
/// text under it. A notice that asks a question has [choices] in place of the
/// main button: one such button per answer, all of equal weight. [onBack] puts
/// a back arrow before the title, for a notice's second step; [contentWidth]
/// keeps the steps equally wide.
class NoticeDialog extends ConsumerWidget {
  final IconData? icon;
  final String title;
  final String message;
  final Widget? preview;
  final Widget? controls;
  final VoidCallback? onBack;

  /// The content's width where the screen has room; null fits the text.
  final double? contentWidth;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final List<NoticeChoice> choices;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const NoticeDialog({
    super.key,
    this.icon,
    required this.title,
    required this.message,
    this.preview,
    this.controls,
    this.onBack,
    this.contentWidth,
    this.primaryLabel,
    this.onPrimary,
    this.choices = const [],
    this.secondaryLabel,
    this.onSecondary,
  }) : assert((primaryLabel != null) != (choices.length > 0),
            'a notice has either a main button or choices');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(tunerThemeProvider);

    final titleText = Text(
      title,
      style: theme.sans(20, weight: FontWeight.w600, color: theme.textPrimary),
    );

    return AlertDialog(
      scrollable: true,
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: icon == null
          ? null
          : ExcludeSemantics(child: Icon(icon, size: 36, color: theme.sharp)),
      title: onBack == null
          ? titleText
          : Row(children: [
              Semantics(
                button: true,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Icon(Icons.arrow_back_rounded,
                          size: 24, color: theme.textSecondary),
                    ),
                  ),
                ),
              ),
              Expanded(child: titleText),
            ]),
      content: SizedBox(
        width: contentWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview != null) ...[
              preview!,
              const SizedBox(height: 16),
            ],
            Text(
              message,
              textAlign: icon == null ? null : TextAlign.center,
              style: theme.sans(16, color: theme.textSecondary),
            ),
            const SizedBox(height: 20),
            if (controls != null) ...[
              controls!,
              const SizedBox(height: 16),
            ],
            if (primaryLabel != null)
              _NoticeButton(
                  label: primaryLabel!, onTap: onPrimary, theme: theme),
            for (final (i, choice) in choices.indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              _NoticeButton(
                label: choice.label,
                onTap: choice.onTap,
                theme: theme,
              ),
            ],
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
      ),
    );
  }
}

/// A notice's full-width button: a main action, or one of its choices.
class _NoticeButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final TunerThemeData theme;

  const _NoticeButton({
    required this.label,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
    );
  }
}
