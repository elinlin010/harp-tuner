import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/pitch_detection_service.dart' show MicErrorKind;
import 'notice_dialog.dart';

/// The one alert for microphone problems: a [NoticeDialog] over the dimmed
/// tuner. Every problem has the same shape so users learn it once: an icon
/// that names it (mic off, a call, …), what happened, how to fix it, and one
/// main button that does the fix.
///
/// Permission comes first: nothing else can work until it's granted.
///
/// Returns true when the user taps the main button (Open Settings when
/// [permissionDenied], else Try Again); false (Cancel) or null (back gesture)
/// leave the tuner stopped. Tapping outside doesn't close it.
Future<bool?> showMicAlert(
  BuildContext context, {
  required bool permissionDenied,
  MicErrorKind? error,
}) =>
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        final (icon, title, message, action) = permissionDenied
            ? (
                Icons.mic_off_rounded,
                l10n.errorMicDeniedTitle,
                l10n.errorMicDeniedMsg,
                l10n.errorMicDeniedBtn,
              )
            : error == MicErrorKind.busy
                ? (
                    // A call is the usual reason iOS/Android won't hand over
                    // the mic.
                    Icons.phone_in_talk_rounded,
                    l10n.errorMicBusyTitle,
                    l10n.errorMicBusyMsg,
                    l10n.errorMicRetryBtn,
                  )
                : (
                    Icons.warning_amber_rounded,
                    l10n.errorMicStartFailedTitle,
                    l10n.errorMicStartFailedMsg,
                    l10n.errorMicRetryBtn,
                  );
        return NoticeDialog(
          icon: icon,
          title: title,
          message: message,
          primaryLabel: action,
          onPrimary: () => Navigator.of(context).pop(true),
          secondaryLabel: l10n.feedbackCancelBtn,
          onSecondary: () => Navigator.of(context).pop(false),
        );
      },
    );
