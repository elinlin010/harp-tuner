import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import 'notice_dialog.dart';

/// What a new install answered. [other] is "None" in Settings: no harp, the
/// tuner shows the nearest note of any instrument.
enum InstrumentAnswer {
  lever(HarpType.leverHarp),
  pedal(HarpType.pedalHarp),
  other(null);

  const InstrumentAnswer(this.harp);

  final HarpType? harp;
}

/// The one-time question a new install gets: which instrument to tune. One
/// tap answers it. Null (Android back gesture) means no answer. Tapping
/// outside doesn't close it.
Future<InstrumentAnswer?> showInstrumentQuestion(BuildContext context) =>
    showDialog<InstrumentAnswer>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        void answer(InstrumentAnswer a) => Navigator.of(context).pop(a);
        return NoticeDialog(
          title: l10n.selectYourInstrument,
          message: l10n.instrumentQuestionMsg,
          choices: [
            NoticeChoice(
              label: l10n.harpTypeLeverHarp,
              onTap: () => answer(InstrumentAnswer.lever),
            ),
            NoticeChoice(
              label: l10n.harpTypePedalHarp,
              onTap: () => answer(InstrumentAnswer.pedal),
            ),
            NoticeChoice(
              label: l10n.instrumentQuestionOther,
              hint: l10n.instrumentQuestionOtherHint,
              onTap: () => answer(InstrumentAnswer.other),
            ),
          ],
        );
      },
    );
