import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../providers/layout_provider.dart';
import 'layout_preview.dart';
import 'notice_dialog.dart';

/// The one-time offer of the device layout. Returns true when the user picks
/// "Try it"; false (Maybe later) or null (back gesture) keep the classic layout.
/// Tapping outside doesn't close it: the user answers it.
Future<bool?> showDeviceLayoutOffer(BuildContext context) => showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return NoticeDialog(
          title: l10n.layoutOfferTitle,
          message: l10n.layoutOfferMsg,
          preview: const LayoutPreview(layout: TunerLayout.device, height: 240),
          primaryLabel: l10n.layoutOfferTryBtn,
          onPrimary: () => Navigator.of(context).pop(true),
          secondaryLabel: l10n.layoutOfferNotNowBtn,
          onSecondary: () => Navigator.of(context).pop(false),
        );
      },
    );
