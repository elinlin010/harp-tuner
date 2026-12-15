import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_string_model.dart';
import '../models/harp_type.dart';
import '../providers/layout_provider.dart';
import '../providers/tuner_provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import 'device_tuner.dart';
import 'mode_toggle.dart';
import 'settings_display.dart';
import 'string_visualizer.dart';
import 'tuner_gauge.dart';
import 'wood_surface.dart';

/// A still of a tuner layout in the current theme, reading an in-tune 3A♭ on
/// a 34-string lever harp: the device layout's case, or the classic screen
/// (settings cards, mode toggle, gauge, strings, Start / Stop) on its page
/// background. Used by the one-time offer and the Settings layout picker.
/// Decorative: no taps, no semantics.
class LayoutPreview extends ConsumerWidget {
  final TunerLayout layout;
  final double height;

  /// Draw the page behind the device case too, so it reads as a whole
  /// screen next to the classic one (the picker). The offer shows the case
  /// alone.
  final bool withPage;

  const LayoutPreview({
    super.key,
    required this.layout,
    required this.height,
    this.withPage = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(tunerThemeProvider);
    final strings = HarpPresets.stringsFor(HarpType.leverHarp);
    final active = strings.where((s) => s.label == '3A♭').firstOrNull;
    final note = active?.label ?? '3A♭';

    final Widget content = switch (layout) {
      TunerLayout.device => DeviceTuner(
        cents: 2,
        noteName: note,
        isListening: true,
        isStale: false,
        harp: HarpType.leverHarp,
        leverStringCount: 34,
        a4Hz: 440,
        strings: strings,
        activeString: active,
        theme: theme,
      ),
      TunerLayout.classic => _ClassicStill(
        note: note,
        strings: strings,
        active: active,
        theme: theme,
      ),
    };

    final framed = layout == TunerLayout.classic || withPage;
    // A still: reduced motion pins the needle on its reading and stops the
    // gauge's in-tune pulse, which would otherwise repaint for as long as
    // the settings sheet is open.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: SizedBox(
            height: height,
            // A phone screen's shape (the board's 390 × 800), so both layouts
            // sit side by side at the same size.
            width: framed ? height * kDeviceWidth / kDeviceHeight : null,
            child: framed
                ? ColoredBox(
                    color: theme.bg,
                    child: ThemedPageBackground(theme: theme, child: content),
                  )
                : content,
          ),
        ),
      ),
    );
  }
}

/// The classic screen on a 390 × 800 board, scaled as one piece.
class _ClassicStill extends StatelessWidget {
  final String note;
  final List<HarpStringModel> strings;
  final HarpStringModel? active;
  final TunerThemeData theme;

  const _ClassicStill({
    required this.note,
    required this.strings,
    required this.active,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: kDeviceWidth,
          height: kDeviceHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              SettingsDisplay(onTap: (_) {}),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    ModeToggle(
                      mode: TunerMode.auto,
                      onChanged: (_) {},
                      theme: theme,
                    ),
                    const Spacer(),
                  ],
                ),
              ),
              Expanded(
                child: TunerGauge(
                  cents: 2,
                  noteName: note,
                  isListening: true,
                  theme: theme,
                ),
              ),
              const SizedBox(height: 10),
              StringVisualizer(
                strings: strings,
                activeString: active,
                theme: theme,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: theme.surface,
                    border: Border.all(color: theme.surfaceRim, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.mic_rounded,
                          size: 28,
                          color: theme.textPrimary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.tunerStartBtn,
                          style: theme.sans(20, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
