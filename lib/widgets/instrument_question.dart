import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import '../theme/theme_provider.dart';
import 'harp_picture.dart';
import 'lever_layout_controls.dart';
import 'notice_dialog.dart';
import 'pick_tile.dart';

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

/// The answer, and for a lever harp (only) its strings.
typedef InstrumentSetup = ({InstrumentAnswer answer, LeverSetup? lever});

/// The one-time question a new install gets: which instrument to tune. The two
/// harps are pictures to pick from; picking the lever harp opens its string
/// count and range in the same dialog, starting at [lever]. Nothing is picked
/// beforehand, so nobody saves an instrument they didn't choose. Null (Android
/// back gesture) means no answer. Tapping outside doesn't close it.
Future<InstrumentSetup?> showInstrumentQuestion(
  BuildContext context, {
  required LeverSetup lever,
}) => showDialog<InstrumentSetup>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _InstrumentQuestion(lever: lever),
);

class _InstrumentQuestion extends ConsumerStatefulWidget {
  final LeverSetup lever;

  const _InstrumentQuestion({required this.lever});

  @override
  ConsumerState<_InstrumentQuestion> createState() =>
      _InstrumentQuestionState();
}

class _InstrumentQuestionState extends ConsumerState<_InstrumentQuestion> {
  InstrumentAnswer? _picked;
  late int _count = widget.lever.count;
  late int? _topIndex = widget.lever.topIndex;

  void _pick(InstrumentAnswer answer) => setState(() => _picked = answer);

  void _save() => Navigator.of(context).pop((
    answer: _picked!,
    lever: _picked == InstrumentAnswer.lever
        ? (count: _count, topIndex: _topIndex)
        : null,
  ));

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
    final theme = ref.watch(tunerThemeProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    final duration = still ? Duration.zero : const Duration(milliseconds: 200);

    Widget tile(InstrumentAnswer answer, String name) {
      final harp = answer.harp;
      final selected = answer == _picked;
      return Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        selected: selected,
        label: name,
        onTap: () => _pick(answer),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _pick(answer),
          child: PickFrame(
            selected: selected,
            theme: theme,
            animDuration: duration,
            color: theme.surfaceHi,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            // The tick sits in the corner: beside the name it would push a
            // long one onto another line.
            child: Stack(
              alignment: harp == null
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.topEnd,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (harp != null) ...[
                        HarpPicture(harp: harp, theme: theme, height: 112),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (harp == null) ...[
                            Icon(
                              Icons.music_note_rounded,
                              size: 20,
                              color: theme.textSecondary,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                              style: theme.sans(
                                15,
                                weight: FontWeight.w600,
                                color: theme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: theme.inTune,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    // Opens under the harps once the lever harp is picked.
    final leverSetup = _picked == InstrumentAnswer.lever
        ? Padding(
            padding: const EdgeInsets.only(top: 12),
            child: PickFrame(
              selected: false,
              theme: theme,
              animDuration: duration,
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 2),
              child: Column(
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
            ),
          )
        : const SizedBox(width: double.infinity);

    return NoticeDialog(
      title: l10n.selectYourInstrument,
      contentWidth: 320,
      controls: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: tile(InstrumentAnswer.lever, l10n.harpTypeLeverHarp),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: tile(InstrumentAnswer.pedal, l10n.harpTypePedalHarp),
                ),
              ],
            ),
          ),
          if (still)
            leverSetup
          else
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: leverSetup,
            ),
          const SizedBox(height: 12),
          tile(InstrumentAnswer.other, l10n.instrumentQuestionOther),
        ],
      ),
      primaryLabel: l10n.instrumentQuestionSaveBtn,
      onPrimary: _picked == null ? null : _save,
    );
  }
}
