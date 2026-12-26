import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_type.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../utils/screen_shape.dart';
import 'instrument_picture.dart';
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

/// The one-time question a new install gets: which instrument to tune. The
/// three answers are equal picture tiles, each with a circle that turns into a
/// tick; picking the lever harp opens its string count and range in the same
/// dialog, starting at [lever]. Nothing is picked beforehand, so nobody saves
/// an instrument they didn't choose. Null (Android back gesture) means no
/// answer. Tapping outside doesn't close it.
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
  static const _contentWidth = 320.0;

  /// Gap between the tiles and the lever harp's strings beside them, on a
  /// phone held sideways.
  static const _sideGap = 12.0;
  static const _tileGap = 8.0;
  static const _tilePadding = 3.0;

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

  /// The tiles' names at 14, or as much smaller as the longest word needs to
  /// stay in one piece on a narrow phone or with large text ("Hakenharfe").
  TextStyle _nameStyle(
    TunerThemeData theme,
    List<String> names,
    double tilesWidth,
  ) {
    // The spacing is set so that what is measured here is what is drawn: the
    // dialog's own text style would add some.
    final style = theme
        .sans(14, weight: FontWeight.w600, color: theme.textPrimary)
        .copyWith(letterSpacing: 0);
    // A tile also has its frame.
    final room = (tilesWidth - 2 * _tileGap) / 3 - 2 * (_tilePadding + 2.5) - 0.5;
    var longest = 0.0;
    for (final word in names.expand((name) => name.split(' '))) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr,
      )..layout();
      longest = max(longest, painter.width);
      painter.dispose();
    }
    return longest <= room
        ? style
        : style.copyWith(fontSize: 14 * room / longest);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = ref.watch(tunerThemeProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    final duration = still ? Duration.zero : const Duration(milliseconds: 200);

    // On a phone held sideways the lever harp's strings open beside the
    // tiles, not under them, and the tiles leave room for that from the
    // start, so they never change size under a finger. (32 each side: the
    // notice's inset and padding there; upright they are 24 each.) A narrow
    // split-screen window has no room beside them.
    final screen = MediaQuery.sizeOf(context).width;
    final beside = isShortAndSideways(context) && screen >= 560;
    final tilesWidth = beside
        ? min(
            300.0,
            (screen -
                    MediaQuery.paddingOf(context).horizontal -
                    2 * 32 -
                    _sideGap) /
                2,
          )
        : min(_contentWidth, screen - 4 * 24);

    final nameStyle = _nameStyle(theme, [
      l10n.harpTypeLeverHarp,
      l10n.harpTypePedalHarp,
      l10n.instrumentQuestionOther,
    ], tilesWidth);
    Widget tile(InstrumentAnswer answer, String name) {
      final selected = answer == _picked;
      return Expanded(
        child: Semantics(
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
              padding: const EdgeInsets.fromLTRB(
                _tilePadding,
                5,
                _tilePadding,
                8,
              ),
              child: Column(
                children: [
                  // Always there: an empty circle says it can be picked.
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 2),
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: selected ? theme.inTune : theme.textSecondary,
                      ),
                    ),
                  ),
                  InstrumentPicture(
                    harp: answer.harp,
                    theme: theme,
                    height: 92,
                  ),
                  const SizedBox(height: 8),
                  Text(name, textAlign: TextAlign.center, style: nameStyle),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Opens once the lever harp is picked.
    final open = _picked == InstrumentAnswer.lever;
    final leverSetup = open
        ? Padding(
            padding: beside
                ? const EdgeInsetsDirectional.only(start: _sideGap)
                : const EdgeInsets.only(top: 12),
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

    final tiles = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tile(InstrumentAnswer.lever, l10n.harpTypeLeverHarp),
          const SizedBox(width: _tileGap),
          tile(InstrumentAnswer.pedal, l10n.harpTypePedalHarp),
          const SizedBox(width: _tileGap),
          tile(InstrumentAnswer.other, l10n.instrumentQuestionOther),
        ],
      ),
    );

    return NoticeDialog(
      title: l10n.selectYourInstrument,
      contentWidth: beside
          ? tilesWidth * (open ? 2 : 1) + (open ? _sideGap : 0)
          : _contentWidth,
      controls: beside
          ? Row(
              children: [
                SizedBox(width: tilesWidth, child: tiles),
                if (open) Expanded(child: leverSetup),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tiles,
                if (still)
                  leverSetup
                else
                  AnimatedSize(
                    duration: duration,
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: leverSetup,
                  ),
              ],
            ),
      primaryLabel: l10n.instrumentQuestionSaveBtn,
      onPrimary: _picked == null ? null : _save,
    );
  }
}
