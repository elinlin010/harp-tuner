import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import '../theme/theme_provider.dart';
import 'lever_layout_controls.dart';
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

/// The lever harp a new install set up: its string count and its top string
/// (a [HarpPresets.leverPool] index; null = the count's default range).
typedef LeverSetup = ({int count, int? topIndex});

/// The answer, and for a lever harp what the user set up. A null [lever] means
/// the default lever harp stays.
typedef InstrumentSetup = ({InstrumentAnswer answer, LeverSetup? lever});

/// The one-time question a new install gets: which instrument to tune. One
/// tap answers it, except that a lever harp then gets a second step for its
/// string count and range, which can be skipped ([askLeverSetup] false leaves
/// it out). Null (Android back gesture) means no answer. Tapping outside
/// doesn't close it.
Future<InstrumentSetup?> showInstrumentQuestion(
  BuildContext context, {
  bool askLeverSetup = true,
}) =>
    showDialog<InstrumentSetup>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _InstrumentQuestion(askLeverSetup: askLeverSetup),
    );

class _InstrumentQuestion extends ConsumerStatefulWidget {
  final bool askLeverSetup;

  const _InstrumentQuestion({required this.askLeverSetup});

  @override
  ConsumerState<_InstrumentQuestion> createState() =>
      _InstrumentQuestionState();
}

class _InstrumentQuestionState extends ConsumerState<_InstrumentQuestion> {
  static const _contentWidth = 320.0;

  bool _settingUpLever = false;
  int _count = HarpPresets.leverStringDefault;
  int? _topIndex;

  void _answer(InstrumentAnswer answer, {LeverSetup? lever}) =>
      Navigator.of(context).pop((answer: answer, lever: lever));

  // As TunerNotifier.setLeverStringCount: a range the user picked keeps its
  // top string while it fits.
  void _setCount(int value) {
    final (count, top) = HarpPresets.leverRange(value, _topIndex);
    setState(() {
      _count = count;
      if (_topIndex != null) _topIndex = top;
    });
  }

  void _setRange(int bottom, int top) => setState(() {
        _count = top - bottom + 1;
        _topIndex = top;
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (!_settingUpLever) {
      return NoticeDialog(
        title: l10n.selectYourInstrument,
        message: l10n.instrumentQuestionMsg,
        contentWidth: _contentWidth,
        choices: [
          NoticeChoice(
            label: l10n.harpTypeLeverHarp,
            onTap: () => widget.askLeverSetup
                ? setState(() => _settingUpLever = true)
                : _answer(InstrumentAnswer.lever),
          ),
          NoticeChoice(
            label: l10n.harpTypePedalHarp,
            onTap: () => _answer(InstrumentAnswer.pedal),
          ),
          NoticeChoice(
            label: l10n.instrumentQuestionOther,
            onTap: () => _answer(InstrumentAnswer.other),
          ),
        ],
      );
    }

    final theme = ref.watch(tunerThemeProvider);
    void back() => setState(() => _settingUpLever = false);
    // Back, by the arrow or by Android's gesture, returns to the instruments.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: NoticeDialog(
        title: l10n.leverSetupTitle,
        message: l10n.leverSetupMsg,
        contentWidth: _contentWidth,
        onBack: back,
        controls: Column(
          children: [
            LeverStringCountRow(
              count: _count,
              onChanged: _setCount,
              theme: theme,
              stacked: true,
            ),
            LeverRangeRow(
              count: _count,
              topIndex: _topIndex,
              onChanged: _setRange,
              theme: theme,
              stacked: true,
            ),
          ],
        ),
        primaryLabel: l10n.leverSetupDoneBtn,
        onPrimary: () => _answer(InstrumentAnswer.lever,
            lever: (count: _count, topIndex: _topIndex)),
        secondaryLabel:
            l10n.leverSetupDefaultBtn(HarpPresets.leverStringDefault),
        onSecondary: () => _answer(InstrumentAnswer.lever),
      ),
    );
  }
}
