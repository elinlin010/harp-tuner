import 'package:flutter/material.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'note_text.dart';

// The lever harp's string count and range: shared by the settings sheet and
// the instrument question's second step.

/// A ◀ or ▶ that moves a value one step; null [onTap] greys it out.
class StepButton extends StatelessWidget {
  final bool pointRight;
  final VoidCallback? onTap;
  final TunerThemeData theme;

  const StepButton({
    super.key,
    required this.pointRight,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 48,
        child: CustomPaint(
          painter: _TrianglePainter(
            pointRight: pointRight,
            color: enabled ? theme.textPrimary : theme.textDim,
          ),
        ),
      ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final bool pointRight;
  final Color color;

  _TrianglePainter({required this.pointRight, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    const h = 14.0; // triangle height
    const w = 12.0; // triangle half-width

    final path = Path();
    if (pointRight) {
      path.moveTo(cx + h / 2, cy);
      path.lineTo(cx - h / 2, cy - w);
      path.lineTo(cx - h / 2, cy + w);
    } else {
      path.moveTo(cx - h / 2, cy);
      path.lineTo(cx + h / 2, cy - w);
      path.lineTo(cx + h / 2, cy + w);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) =>
      old.pointRight != pointRight || old.color != color;
}

// ── Lever string count slider ─────────────────────────────────────────────────

/// Label, slider and value on one line; [stacked] puts the slider on a line of
/// its own, for a dialog too narrow for all three.
class LeverStringCountRow extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;
  final TunerThemeData theme;
  final bool stacked;

  const LeverStringCountRow({
    super.key,
    required this.count,
    required this.onChanged,
    required this.theme,
    this.stacked = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = l10n.settingsLeverStringCountLabel;
    final name = Text(
      label,
      style:
          theme.sans(16, weight: FontWeight.w600, color: theme.textPrimary),
      overflow: TextOverflow.ellipsis,
      maxLines: stacked ? 2 : 1,
    );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: theme.inTune,
        inactiveTrackColor: theme.surfaceRim,
        thumbColor: theme.inTune,
        overlayColor: theme.inTune.withValues(alpha: 0.12),
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      child: Slider(
        value: count.toDouble(),
        min: HarpPresets.leverStringMin.toDouble(),
        max: HarpPresets.leverStringMax.toDouble(),
        divisions: HarpPresets.leverStringMax - HarpPresets.leverStringMin,
        semanticFormatterCallback: (v) =>
            '$label ${l10n.settingsLeverStringCountValue(v.round())}',
        onChanged: (v) => onChanged(v.round()),
      ),
    );
    final value = Text(
      l10n.settingsLeverStringCountValue(count),
      style: theme.sans(16, weight: FontWeight.w600, color: theme.inTune),
      maxLines: 1,
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: name),
            const SizedBox(width: 8),
            value,
          ]),
          slider,
        ],
      );
    }
    return Row(
      children: [
        Flexible(flex: 0, child: name),
        Expanded(child: slider),
        value,
      ],
    );
  }
}

// ── Lever range (lowest – highest string) ─────────────────────────────────────

/// One row: label, then the lowest and highest string, each with ◀ ▶ that
/// move it one diatonic string. The string count follows the span (19–40).
/// [stacked] gives each string a row and a label of its own, for a dialog too
/// narrow for both.
class LeverRangeRow extends StatelessWidget {
  final int count;
  final int? topIndex;
  final void Function(int bottomIndex, int topIndex) onChanged;
  final TunerThemeData theme;
  final bool stacked;

  const LeverRangeRow({
    super.key,
    required this.count,
    required this.topIndex,
    required this.onChanged,
    required this.theme,
    this.stacked = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (c, top) = HarpPresets.leverRange(count, topIndex);
    final bottom = top - c + 1;
    final pool = HarpPresets.leverPool;
    final canGrow = c < HarpPresets.leverStringMax;
    final canShrink = c > HarpPresets.leverStringMin;
    final lowest = _LeverNoteStepper(
      key: const ValueKey('lever-lowest'),
      semanticLabel: l10n.settingsLeverLowestLabel,
      index: bottom,
      onDown: bottom > 0 && canGrow ? () => onChanged(bottom - 1, top) : null,
      onUp: canShrink ? () => onChanged(bottom + 1, top) : null,
      theme: theme,
    );
    final highest = _LeverNoteStepper(
      key: const ValueKey('lever-highest'),
      semanticLabel: l10n.settingsLeverHighestLabel,
      index: top,
      onDown: canShrink ? () => onChanged(bottom, top - 1) : null,
      onUp: top < pool.length - 1 && canGrow
          ? () => onChanged(bottom, top + 1)
          : null,
      theme: theme,
    );
    Text label(String text, {int maxLines = 1}) => Text(
          text,
          style: theme.sans(16,
              weight: FontWeight.w600, color: theme.textPrimary),
          overflow: TextOverflow.ellipsis,
          maxLines: maxLines,
        );
    // The stepper beside it says the same name to screen readers.
    Widget stringLabel(String text) =>
        Expanded(child: ExcludeSemantics(child: label(text, maxLines: 2)));
    if (stacked) {
      return Column(
        children: [
          Row(children: [
            stringLabel(l10n.settingsLeverLowestLabel),
            lowest,
          ]),
          Row(children: [
            stringLabel(l10n.settingsLeverHighestLabel),
            highest,
          ]),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: label(l10n.settingsLeverRangeLabel)),
        lowest,
        Text('–', style: theme.sans(16, color: theme.textSecondary)),
        highest,
      ],
    );
  }
}

class _LeverNoteStepper extends StatelessWidget {
  final String semanticLabel;

  /// The string shown, as a [HarpPresets.leverPool] index.
  final int index;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final TunerThemeData theme;

  const _LeverNoteStepper({
    super.key,
    required this.semanticLabel,
    required this.index,
    required this.onDown,
    required this.onUp,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final pool = HarpPresets.leverPool;
    // One adjustable control to a screen reader, like the slider: the arrows
    // alone would be two buttons with no name.
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: semanticLabel,
      value: pool[index].label,
      decreasedValue: onDown == null ? null : pool[index - 1].label,
      increasedValue: onUp == null ? null : pool[index + 1].label,
      onDecrease: onDown,
      onIncrease: onUp,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StepButton(pointRight: false, onTap: onDown, theme: theme),
          SizedBox(
            width: 44,
            child: NoteText(
              pool[index].label,
              textAlign: TextAlign.center,
              style: theme.sans(16,
                  weight: FontWeight.w600, color: theme.inTune),
            ),
          ),
          StepButton(pointRight: true, onTap: onUp, theme: theme),
        ],
      ),
    );
  }
}
