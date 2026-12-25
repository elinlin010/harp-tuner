import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The frame of a tile you choose between others (the settings' layout picker,
/// the instrument question): a quiet rim, or a glowing accent ring when
/// [selected]. Picking it doesn't change its size.
class PickFrame extends StatelessWidget {
  final bool selected;
  final Widget child;
  final TunerThemeData theme;
  final Duration animDuration;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const PickFrame({
    super.key,
    required this.selected,
    required this.child,
    required this.theme,
    required this.animDuration,
    this.padding = const EdgeInsets.all(6),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final accent = theme.inTune;
    final rim = (theme.isWood ? WoodMaterials.goldRim : theme.surfaceRim)
        .withValues(alpha: 0.6);
    return AnimatedContainer(
      duration: animDuration,
      // The thinner rim leaves room for the ring.
      padding: selected ? padding : padding.add(const EdgeInsets.all(1)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? accent : rim,
          width: selected ? 2.5 : 1.5,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
