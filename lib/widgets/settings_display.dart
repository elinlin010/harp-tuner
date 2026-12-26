import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import '../providers/tuner_provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import 'wood_surface.dart';

enum SettingsSection { instrument, a4, stringCount, usageStats }

/// The instrument as the settings cards and the device layout's instrument
/// key show it: "Lever · 34", "Pedal" or "None".
String instrumentDisplayValue(
  AppLocalizations l10n,
  HarpType? harp,
  int leverStringCount,
) => switch (harp) {
  HarpType.leverHarp =>
    '${l10n.settingsDisplayHarpLever} · $leverStringCount',
  HarpType.pedalHarp => l10n.settingsDisplayHarpPedal,
  null => l10n.settingsInstrumentNone,
};

class SettingsDisplay extends ConsumerWidget {
  final ValueChanged<SettingsSection> onTap;

  /// Stack the cards, for the narrow column beside the gauge on a phone held
  /// sideways.
  final bool stacked;

  const SettingsDisplay({
    super.key,
    required this.onTap,
    this.stacked = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tuner = ref.watch(tunerProvider);
    final theme = ref.watch(tunerThemeProvider);

    final instrumentValue =
        instrumentDisplayValue(l10n, tuner.selectedHarp, tuner.leverStringCount);

    final instrument = _SettingsDisplayCard(
      label: l10n.settingsDisplayLabelInstrument,
      value: instrumentValue,
      onTap: () => onTap(SettingsSection.instrument),
      theme: theme,
    );
    final a4 = _SettingsDisplayCard(
      label: l10n.settingsDisplayLabelA4,
      value: '${tuner.a4Hz} Hz',
      onTap: () => onTap(SettingsSection.a4),
      theme: theme,
    );

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [instrument, const SizedBox(height: 8), a4],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Row(
        children: [
          Expanded(child: instrument),
          const SizedBox(width: 6),
          Expanded(child: a4),
        ],
      ),
    );
  }
}

class _SettingsDisplayCard extends StatelessWidget {
  static const _radius = BorderRadius.all(Radius.circular(10));

  final String label;
  final String value;
  final VoidCallback onTap;
  final TunerThemeData theme;

  const _SettingsDisplayCard({
    required this.label,
    required this.value,
    required this.onTap,
    required this.theme,
  });

  Widget _content() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme
              .sans(10, weight: FontWeight.w600, color: theme.textSecondary)
              .copyWith(letterSpacing: 0.8),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.sans(13, weight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );

  // Wood themes: grain card with a 1px gold border.
  Widget _woodCard(WoodFinish wood) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: theme.cardShadow,
      ),
      child: WoodSurface(
        color: theme.surface,
        dark: wood.darkGrain,
        borderRadius: _radius,
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(
            borderRadius: _radius,
            side: BorderSide(color: theme.cardBorder, width: 1),
          ),
          child: InkWell(
            borderRadius: _radius,
            onTap: onTap,
            child: _content(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wood = theme.wood;
    if (wood != null) {
      return Semantics(
        button: true,
        label: '$label, $value',
        child: _woodCard(wood),
      );
    }
    return Semantics(
      button: true,
      label: '$label, $value',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: _radius,
          boxShadow: theme.cardShadow,
        ),
        child: Material(
          color: theme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: _radius,
            side: BorderSide(color: theme.cardBorder, width: 1),
          ),
          child: InkWell(
            borderRadius: _radius,
            onTap: onTap,
            child: _content(),
          ),
        ),
      ),
    );
  }
}
