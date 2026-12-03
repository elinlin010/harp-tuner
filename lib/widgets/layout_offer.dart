import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import '../providers/tuner_provider.dart';
import '../theme/theme_provider.dart';
import 'device_tuner.dart';
import 'notice_dialog.dart';

/// The one-time offer of the device layout. Returns true when the user picks
/// "Try it"; false (Not now) or null (back gesture) keep the classic layout.
/// Tapping outside doesn't close it: the user answers it.
Future<bool?> showDeviceLayoutOffer(BuildContext context) => showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return NoticeDialog(
          title: l10n.layoutOfferTitle,
          message: l10n.layoutOfferMsg,
          preview: const _DevicePreview(),
          primaryLabel: l10n.layoutOfferTryBtn,
          onPrimary: () => Navigator.of(context).pop(true),
          secondaryLabel: l10n.layoutOfferNotNowBtn,
          onSecondary: () => Navigator.of(context).pop(false),
        );
      },
    );

/// Shown after the user declines the offer: where to switch later.
Future<void> showDeviceLayoutLater(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return NoticeDialog(
          title: l10n.layoutLaterTitle,
          message: l10n.layoutLaterMsg(
              l10n.settingsThemeLabel, l10n.settingsDeviceLayoutToggle),
          primaryLabel: l10n.layoutLaterOkBtn,
          onPrimary: () => Navigator.of(context).pop(),
        );
      },
    );

/// A still of the device layout in the current theme, reading an in-tune
/// 3A♭ on a 34-string lever harp. Decorative: no taps, no semantics.
class _DevicePreview extends ConsumerWidget {
  const _DevicePreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(tunerThemeProvider);
    final strings = HarpPresets.stringsFor(HarpType.leverHarp);
    final active = strings.where((s) => s.label == '3A♭').firstOrNull;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: 240,
          child: DeviceTuner(
            cents: 2,
            noteName: active?.label ?? '3A♭',
            detectedHz: 415.8,
            isListening: true,
            isStale: false,
            mode: TunerMode.auto,
            harp: HarpType.leverHarp,
            leverStringCount: 34,
            a4Hz: 440,
            strings: strings,
            activeString: active,
            theme: theme,
          ),
        ),
      ),
    );
  }
}
