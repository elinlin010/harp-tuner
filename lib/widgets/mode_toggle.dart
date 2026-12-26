import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../providers/tuner_provider.dart';
import '../theme/app_theme.dart';

class ModeToggle extends StatelessWidget {
  final TunerMode mode;
  final ValueChanged<TunerMode> onChanged;
  final TunerThemeData theme;

  /// Fill the width given and name both modes, instead of only the active one
  /// in a pill as wide as it needs: over the Start / Stop button of the classic
  /// layout held sideways.
  final bool fill;

  const ModeToggle({
    super.key,
    required this.mode,
    required this.onChanged,
    required this.theme,
    this.fill = false,
  });

  // Filling, each tab gets width in proportion to what it shows: "Riferimento"
  // needs far more than "Auto", and both keep the same text size this way.
  Widget _share(BuildContext context, _Tab tab) {
    if (!fill) return tab;
    final text = TextPainter(
      text: TextSpan(text: tab.label, style: tab._labelStyle(null)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = text.width + _Tab._iconWidth + 2 * _Tab._fillPadding;
    text.dispose();
    return Expanded(flex: width.ceil(), child: tab);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.surfaceHi,
        borderRadius: BorderRadius.circular(20),
        border: Border.fromBorderSide(theme.chipBorder),
      ),
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          return Row(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            children: [
              _share(
                context,
                _Tab(
                  // Tuning fork concept: graphic_eq shows frequency bars (pitch analysis)
                  icon: Icons.graphic_eq_rounded,
                  label: l10n.modeAuto,
                  active: mode == TunerMode.auto,
                  onTap: () => onChanged(TunerMode.auto),
                  theme: theme,
                  fill: fill,
                ),
              ),
              _share(
                context,
                _Tab(
                  icon: Icons.volume_up_rounded,
                  label: l10n.modeReference,
                  active: mode == TunerMode.reference,
                  onTap: () => onChanged(TunerMode.reference),
                  theme: theme,
                  fill: fill,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final TunerThemeData theme;
  final bool fill;

  const _Tab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.theme,
    required this.fill,
  });

  static const _iconSize = 14.0;
  static const _iconGap = 5.0;
  static const _iconWidth = _iconSize + _iconGap;
  static const _fillPadding = 6.0;

  TextStyle _labelStyle(Color? color) =>
      theme.sans(12, weight: FontWeight.w600, color: color);

  @override
  Widget build(BuildContext context) {
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    // Wood themes: the active tab is gold leaf with dark lettering.
    final isWood = theme.isWood;
    final activeColor = isWood ? WoodMaterials.onGold : theme.inTune;

    // A name has to be read, so it is less dim than an icon alone.
    final color = active
        ? activeColor
        : fill
        ? theme.textSecondary
        : theme.textDim;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: _iconSize, color: color),
        // Label slides in/out via ClipRect + AnimatedAlign widthFactor.
        // widthFactor 0→1 collapses/expands the label width while the
        // AnimatedContainer below simultaneously adjusts the padding,
        // giving a single smooth pill-resize animation.
        ClipRect(
          child: AnimatedAlign(
            duration: animDuration,
            curve: Curves.easeInOut,
            alignment: Alignment.centerLeft,
            widthFactor: active || fill ? 1.0 : 0.0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: _iconGap),
                Text(label, style: _labelStyle(fill ? color : activeColor)),
              ],
            ),
          ),
        ),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeInOut,
        // Filling: 46 tall with the toggle's own edge, however small the
        // label.
        alignment: fill ? Alignment.center : null,
        constraints: fill ? const BoxConstraints(minHeight: 40) : null,
        padding: fill
            ? const EdgeInsets.symmetric(horizontal: _fillPadding, vertical: 8)
            : EdgeInsets.symmetric(horizontal: active ? 12 : 9, vertical: 12),
        decoration: isWood
            ? BoxDecoration(
                gradient: active
                    ? WoodMaterials.goldGradient
                    : WoodMaterials.goldGradient.scale(0.0),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: active
                      ? WoodMaterials.goldHighlight
                      : WoodMaterials.goldHighlight.withValues(alpha: 0.0),
                  width: 0.5,
                ),
              )
            : BoxDecoration(
                color: active
                    ? theme.inTune.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(17),
                border: active
                    ? Border.all(
                        color: theme.inTune.withValues(alpha: 0.45),
                        width: 0.5,
                      )
                    : null,
              ),
        child: fill
            ? FittedBox(fit: BoxFit.scaleDown, child: content)
            : content,
      ),
    );
  }
}
