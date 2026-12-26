import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/data/harp_presets.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_string_model.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/layout_provider.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/feedback_service.dart';
import 'package:harp_tuner/services/pitch_detection_service.dart';
import 'package:harp_tuner/theme/app_theme.dart';
import 'package:harp_tuner/theme/theme_provider.dart';
import 'package:harp_tuner/widgets/device_tuner.dart';
import 'package:harp_tuner/widgets/mode_toggle.dart';
import 'package:harp_tuner/widgets/note_text.dart';
import 'package:harp_tuner/widgets/settings_display.dart';
import 'package:harp_tuner/widgets/string_visualizer.dart';
import 'package:harp_tuner/widgets/tuner_gauge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The tuner held sideways (and turned while in use): both layouts, the
/// notices, the tuning reminder and the settings sheet.

/// A tuner that never touches the mic.
class _StubTuner extends TunerNotifier {
  _StubTuner(this.initial);
  final TunerState initial;
  int listenToggles = 0;

  @override
  TunerState build() => initial;

  @override
  void toggleListening() {
    listenToggles++;
    state = state.copyWith(isListening: !state.isListening);
  }

  @override
  Future<void> setTunerMode(TunerMode mode) async =>
      state = state.copyWith(tunerMode: mode);

  @override
  void precomputeReferenceTones() {}

  @override
  void clearMicProblem() =>
      state = state.copyWith(clearMicError: true, permissionDenied: false);

  void hold(TunerState next) => state = next;
}

typedef _Device = ({String name, Size size, EdgeInsets insets});

// Logical sizes; phones with their notch and home indicator insets.
const _smallestAndroid = (
  name: 'a small Android phone',
  size: Size(640, 360),
  insets: EdgeInsets.only(top: 24),
);
const _phones = <_Device>[
  _smallestAndroid,
  (name: 'the first iPhone SE', size: Size(568, 320), insets: EdgeInsets.zero),
  (name: 'an iPhone SE', size: Size(667, 375), insets: EdgeInsets.zero),
  (
    name: 'an iPhone 17',
    size: Size(874, 402),
    insets: EdgeInsets.fromLTRB(62, 0, 62, 21),
  ),
  (
    name: 'a tall Android phone',
    size: Size(915, 412),
    insets: EdgeInsets.fromLTRB(40, 24, 0, 24),
  ),
];
const _ipads = <_Device>[
  (
    name: 'an iPad 11',
    size: Size(1194, 834),
    insets: EdgeInsets.fromLTRB(0, 24, 0, 20),
  ),
  (
    name: 'an iPad 13',
    size: Size(1366, 1024),
    insets: EdgeInsets.fromLTRB(0, 24, 0, 20),
  ),
];
const _upright = (
  name: 'an iPhone 17 upright',
  size: Size(402, 874),
  insets: EdgeInsets.fromLTRB(0, 62, 0, 34),
);

void _hold(WidgetTester tester, _Device device) {
  final insets = device.insets;
  final padding = FakeViewPadding(
    left: insets.left,
    top: insets.top,
    right: insets.right,
    bottom: insets.bottom,
  );
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = device.size;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  addTearDown(tester.view.reset);
}

// The listen buttons pulse forever, so pumpAndSettle never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<_StubTuner> _open(
  WidgetTester tester, {
  required bool classic,
  TunerState state = const TunerState(selectedHarp: HarpType.leverHarp),
  Locale locale = const Locale('en'),
  TunerThemeData? theme,
  InstallCohort cohort = InstallCohort.upgrade,
}) async {
  SharedPreferences.setMockInitialValues({
    LayoutNotifier.kDeviceLayoutKey: !classic,
  });
  final tuner = _StubTuner(state);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tunerProvider.overrideWith(() => tuner),
        startupCohortProvider.overrideWithValue(cohort),
        if (theme != null) startupThemeProvider.overrideWithValue(theme),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: const TunerScreen(),
      ),
    ),
  );
  await _settle(tester);
  return tuner;
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(TunerScreen)))!;

final _strings = HarpPresets.stringsFor(HarpType.leverHarp);
HarpStringModel _string(String label) =>
    _strings.firstWhere((s) => s.label == label);

TunerState _tuning(
  HarpStringModel string, {
  double cents = 2,
  bool reminder = false,
}) => TunerState(
  selectedHarp: HarpType.leverHarp,
  isListening: true,
  cents: cents,
  detectedHz: string.frequency,
  closestNoteName: '${string.noteWithAccidental}${string.octave}',
  showTuningReminder: reminder,
);

Rect _reminder(WidgetTester tester) => tester.getRect(
  find
      .descendant(of: find.byType(SnackBar), matching: find.byType(Material))
      .first,
);

/// Where the lit string's name is drawn.
double _railX(WidgetTester tester, HarpStringModel string) => tester
    .getCenter(
      find
          .descendant(
            of: find.byType(StringVisualizer),
            matching: find.byWidgetPredicate(
              (w) => w is NoteText && w.text == string.label,
            ),
          )
          .first,
    )
    .dx;

// The settings key says what it is, whole, and not by its icon alone.
void _expectSettingsWord(WidgetTester tester, AppLocalizations l10n) {
  final word = find.text(l10n.settingsTitle);
  expect(word.hitTestable(), findsOneWidget);
  final text = tester.renderObject<RenderParagraph>(
    find.descendant(of: word, matching: find.byType(RichText)),
  );
  expect(
    text.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(text.size.width + 0.01),
  );
}

void main() {
  group('Tuner layout', () {
    List<String> keyLabels(AppLocalizations l10n, {required bool listening}) =>
        [
          listening ? l10n.tunerStopBtn : l10n.tunerStartBtn,
          l10n.settingsTitle,
        ];

    for (final device in [..._phones, ..._ipads]) {
      testWidgets('on ${device.name}: whole on screen, big keys, and the '
          'reminder covers none of them', (tester) async {
        _hold(tester, device);
        await _open(tester, classic: false);
        expect(tester.takeException(), isNull);
        expect(
          tester.widget<DeviceTuner>(find.byType(DeviceTuner)).sideways,
          isTrue,
        );
        await tester.tap(find.text('Start Tuning'));
        await _settle(tester);
        expect(find.byType(SnackBar), findsOneWidget);

        final safe = device.insets.deflateRect(Offset.zero & device.size);
        final card = _reminder(tester);
        for (final label in [
          'Stop',
          'HARP, Lever · 34',
          'A4, 440 Hz',
          'Settings',
        ]) {
          final key = tester.getRect(find.bySemanticsLabel(label));
          expect(key.bottom, lessThanOrEqualTo(card.top), reason: label);
          // The whole case is scaled; on the first iPhone SE a little below 44.
          expect(
            key.shortestSide,
            greaterThanOrEqualTo(device.size.width < 600 ? 40 : 44),
            reason: label,
          );
          expect(safe.contains(key.topLeft), isTrue, reason: label);
          expect(safe.contains(key.bottomRight), isTrue, reason: label);
        }
      });
    }

    testWidgets('note, lights and lit string share one line, and Stop has the '
        'right side to itself', (tester) async {
      final string = _string('3A♭');
      _hold(tester, _smallestAndroid);
      final tuner = await _open(tester, classic: false);
      tuner.hold(_tuning(string));
      await _settle(tester);
      final middle = _smallestAndroid.size.width / 2;
      expect(_railX(tester, string), moreOrLessEquals(middle, epsilon: 2));
      final lights = tester.getRect(
        find.bySemanticsLabel(_l10n(tester).pitchLightInTuneLabel),
      );
      expect(lights.center.dx, moreOrLessEquals(middle, epsilon: 1));
      expect(
        lights.bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byType(StringVisualizer)).top,
        ),
      );
      for (final label in ['HARP, Lever · 34', 'A4, 440 Hz', 'Settings']) {
        expect(
          tester.getRect(find.bySemanticsLabel(label)).right,
          lessThan(middle),
          reason: label,
        );
      }
      expect(
        tester.getRect(find.bySemanticsLabel('Stop')).left,
        greaterThan(middle),
      );
    });

    testWidgets('a phone held upright keeps its upright case', (tester) async {
      _hold(tester, _upright);
      await _open(tester, classic: false);
      expect(
        tester.widget<DeviceTuner>(find.byType(DeviceTuner)).sideways,
        isFalse,
      );
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('keys keep their words and stay clear in $locale', (
        tester,
      ) async {
        _hold(tester, _smallestAndroid);
        for (final harp in [null, ...HarpType.values]) {
          final tuner = await _open(
            tester,
            classic: false,
            locale: locale,
            state: TunerState(selectedHarp: harp),
          );
          final l10n = _l10n(tester);
          for (final label in keyLabels(l10n, listening: false)) {
            expect(find.bySemanticsLabel(label), findsOneWidget);
          }
          _expectSettingsWord(tester, l10n);
          tuner.toggleListening();
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: '$harp');
          if (harp == null) continue;
          final top = _reminder(tester).top;
          for (final label in keyLabels(l10n, listening: true)) {
            expect(
              tester.getRect(find.bySemanticsLabel(label)).bottom,
              lessThanOrEqualTo(top),
              reason: label,
            );
          }
        }
      });
    }

    testWidgets('every theme draws it', (tester) async {
      _hold(tester, _phones[3]);
      for (final theme in TunerThemes.all) {
        await _open(
          tester,
          classic: false,
          theme: theme,
          state: _tuning(_string('3A♭'), cents: -24),
        );
        expect(tester.takeException(), isNull, reason: theme.id);
      }
    });
  });

  group('Classic layout', () {
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('fits every phone in $locale', (tester) async {
        FeedbackService.instance.availableForTest = true;
        addTearDown(() => FeedbackService.instance.availableForTest = false);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final device in _phones) {
          _hold(tester, device);
          for (final scale in [1.0, 1.3]) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            for (final state in [
              const TunerState(),
              const TunerState(selectedHarp: HarpType.pedalHarp),
              _tuning(_string('3A♭'), reminder: true),
            ]) {
              await _open(tester, classic: true, locale: locale, state: state);
              final where = '${device.name}, $scale×, ${state.selectedHarp}';
              expect(tester.takeException(), isNull, reason: where);

              // Laid out like the Tuner layout: the cards that open
              // settings on the left, Start / Stop on the right with the mode
              // toggle over it, both columns as tall as the gauge's card.
              final l10n = _l10n(tester);
              final safe = device.insets.deflateRect(
                Offset.zero & device.size,
              );
              final gauge = tester.getRect(find.byType(TunerGauge));
              expect(gauge.height, greaterThan(100), reason: where);
              final cards = [
                for (final card in find
                    .descendant(
                      of: find.byType(SettingsDisplay),
                      matching: find.byType(InkWell),
                    )
                    .evaluate())
                  tester.getRect(find.byWidget(card.widget)),
              ];
              expect(cards, hasLength(3), reason: where);
              final listen = tester.getRect(
                find
                    .ancestor(
                      of: find.text(
                        state.isListening
                            ? l10n.tunerStopBtn
                            : l10n.tunerStartBtn,
                      ),
                      matching: find.byType(GestureDetector),
                    )
                    .first,
              );
              expect(cards.last.bottom, moreOrLessEquals(listen.bottom));
              for (final button in [...cards, listen]) {
                expect(button.shortestSide, greaterThanOrEqualTo(44));
                expect(safe.contains(button.topLeft), isTrue, reason: where);
                expect(
                  safe.contains(button.bottomRight),
                  isTrue,
                  reason: where,
                );
              }
              for (final card in cards) {
                expect(card.right, lessThanOrEqualTo(gauge.left + 0.01));
              }
              expect(listen.left, greaterThanOrEqualTo(gauge.right - 0.01));
              final toggle = find.byType(ModeToggle);
              if (state.selectedHarp == null) {
                expect(toggle, findsNothing);
                expect(listen.top, moreOrLessEquals(cards.first.top));
              } else {
                final rect = tester.getRect(toggle);
                expect(rect.top, moreOrLessEquals(cards.first.top));
                expect(rect.bottom, lessThan(listen.top));
                expect(rect.left, moreOrLessEquals(listen.left));
                expect(rect.right, moreOrLessEquals(listen.right));
                expect(rect.height, greaterThanOrEqualTo(44));
                // Both modes are named, whole and at one readable size.
                final sizes = [
                  for (final name in [l10n.modeAuto, l10n.modeReference])
                    tester.getRect(find.text(name)).height /
                        tester.getSize(find.text(name)).height,
                ];
                expect(sizes.first, moreOrLessEquals(sizes.last, epsilon: 0.05));
                if (scale == 1.0 && device.size.width > 600) {
                  expect(sizes.last, greaterThan(0.8), reason: where);
                }
              }
              _expectSettingsWord(tester, l10n);
            }
          }
        }
      });
    }

    testWidgets('the needle points at the lit string below it', (tester) async {
      // With the notch on one side only, too.
      final string = _string('3A♭');
      for (final device in _phones) {
        _hold(tester, device);
        final tuner = await _open(tester, classic: true);
        tuner.hold(_tuning(string));
        await _settle(tester);
        expect(
          tester.getCenter(find.byType(TunerGauge)).dx,
          moreOrLessEquals(_railX(tester, string), epsilon: 1),
          reason: device.name,
        );
      }
    });

    testWidgets('an iPad keeps the upright arrangement', (tester) async {
      _hold(tester, _ipads.first);
      await _open(tester, classic: true);
      expect(
        tester.widget<TunerGauge>(find.byType(TunerGauge)).compact,
        isFalse,
      );
    });
  });

  group('turning the phone while tuning', () {
    for (final classic in [true, false]) {
      testWidgets(classic ? 'Classic layout' : 'Tuner layout', (tester) async {
        final string = _string('3A♭');
        _hold(tester, _upright);
        final tuner = await _open(tester, classic: classic);
        tuner.toggleListening();
        await _settle(tester);
        tuner.hold(_tuning(string, reminder: true));
        await _settle(tester);
        expect(find.byType(SnackBar), findsOneWidget);
        final tunerFace = find.byType(classic ? TunerGauge : DeviceTuner);
        final gauge = tester.element(tunerFace);
        final rail = tester.state(find.byType(StringVisualizer));

        for (final device in [_phones[3], _upright, _phones[0], _upright]) {
          _hold(tester, device);
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: device.name);
          // Still listening, with the same needle and rail, the reminder
          // still up, and the lit string in the middle.
          expect(tuner.state.isListening, isTrue);
          expect(tuner.listenToggles, 1);
          expect(tester.element(tunerFace), same(gauge));
          expect(tester.state(find.byType(StringVisualizer)), same(rail));
          expect(find.byType(SnackBar), findsOneWidget);
          expect(
            _railX(tester, string),
            moreOrLessEquals(device.size.width / 2, epsilon: 2),
            reason: device.name,
          );
        }
      });
    }

    testWidgets('with no string lit, the middle of the rail stays put', (
      tester,
    ) async {
      _hold(tester, _upright);
      await _open(tester, classic: true);
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(StringVisualizer),
          matching: find.byType(Scrollable),
        ),
      );
      scroll.position.jumpTo(700);
      await _settle(tester);
      double middle() =>
          scroll.position.pixels + scroll.position.viewportDimension / 2;
      final before = middle();
      _hold(tester, _smallestAndroid);
      await _settle(tester);
      expect(middle(), moreOrLessEquals(before, epsilon: 1));
    });
  });

  group('notices on a small phone', () {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final (scale, bold) in [(1.0, false), (1.3, false), (1.0, true)]) {
        testWidgets('instrument question in $locale at $scale×'
            '${bold ? ', bold' : ''}', (tester) async {
          _hold(tester, _smallestAndroid);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              FakeAccessibilityFeatures(boldText: bold);
          addTearDown(() {
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          await _open(
            tester,
            classic: false,
            locale: locale,
            cohort: InstallCohort.fresh,
            state: const TunerState(
              selectedHarp: HarpType.leverHarp,
              instrumentQuestionDue: true,
            ),
          );
          final l10n = _l10n(tester);
          final lever = find.text(l10n.harpTypeLeverHarp);
          final before = tester.getSize(lever);
          await tester.ensureVisible(lever);
          await tester.tap(lever);
          await _settle(tester);
          expect(tester.takeException(), isNull);
          // The tiles stay as they were when the strings open beside them.
          expect(tester.getSize(lever), before);
          for (final label in [
            l10n.settingsLeverStringCountLabel,
            l10n.settingsLeverLowestLabel,
            l10n.settingsLeverHighestLabel,
          ]) {
            final text = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(label),
                matching: find.byType(RichText),
              ),
            );
            expect(text.didExceedMaxLines, isFalse, reason: label);
          }
          final save = find.text(l10n.instrumentQuestionSaveBtn);
          if (scale == 1.0) {
            // Everything in view without scrolling.
            expect(lever.hitTestable(), findsOneWidget);
            expect(save.hitTestable(), findsOneWidget);
          }
          await tester.ensureVisible(save);
          await tester.tap(save);
          await _settle(tester);
          expect(tester.takeException(), isNull);
          expect(save, findsNothing);
          // The note saying where to change it leaves that key in view.
          if (scale == 1.0) {
            expect(
              tester
                  .getRect(find.textContaining(l10n.settingsDisplayHarpLever))
                  .bottom,
              lessThanOrEqualTo(_reminder(tester).top),
            );
          }
        });
      }

      testWidgets('mic alert, usage notice and layout offer in $locale', (
        tester,
      ) async {
        _hold(tester, _smallestAndroid);
        addTearDown(() => LayoutNotifier.offerEnabled = false);
        for (final state in const [
          TunerState(permissionDenied: true),
          TunerState(micError: MicErrorKind.busy),
          TunerState(micError: MicErrorKind.failed),
          TunerState(usageStatsNoticeDue: true),
          TunerState(),
        ]) {
          LayoutNotifier.offerEnabled = state == const TunerState();
          final tuner = await _open(
            tester,
            classic: true,
            locale: locale,
            state: TunerState(usageStatsNoticeDue: state.usageStatsNoticeDue),
          );
          tuner.hold(state);
          await _settle(tester);
          expect(tester.takeException(), isNull);
          final l10n = _l10n(tester);
          final buttons = state.permissionDenied
              ? [l10n.errorMicDeniedBtn, l10n.feedbackCancelBtn]
              : state.micError != null
              ? [l10n.errorMicRetryBtn, l10n.feedbackCancelBtn]
              : state.usageStatsNoticeDue
              ? [l10n.usageStatsNoticeKeepBtn, l10n.usageStatsNoticeSettingsBtn]
              : [l10n.layoutOfferTryBtn, l10n.layoutOfferNotNowBtn];
          for (final label in buttons) {
            expect(find.text(label).hitTestable(), findsOneWidget);
          }
        }
      });
    }
  });

  // Android split screen: wider than tall, with little width for the controls
  // on both sides of the gauge.
  testWidgets('the classic layout fits a narrow split-screen window', (
    tester,
  ) async {
    FeedbackService.instance.availableForTest = true;
    addTearDown(() => FeedbackService.instance.availableForTest = false);
    _hold(tester, (
      name: 'half a phone screen',
      size: const Size(412, 400),
      insets: EdgeInsets.zero,
    ));
    await _open(tester, classic: true, state: _tuning(_string('3A♭')));
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(TunerGauge)).width,
      greaterThan(170),
    );
    expect(find.text('Stop').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Settings').hitTestable(), findsOneWidget);
  });

  testWidgets('the classic layout survives a very short window', (
    tester,
  ) async {
    for (final height in [270.0, 220.0, 180.0]) {
      _hold(tester, (
        name: 'a floating window',
        size: Size(480, height),
        insets: EdgeInsets.zero,
      ));
      await _open(tester, classic: true, state: _tuning(_string('3A♭')));
      expect(tester.takeException(), isNull, reason: '$height');
      expect(find.text('Stop').hitTestable(), findsOneWidget);
    }
  });

  testWidgets('the feedback dialog works above the keyboard', (tester) async {
    FeedbackService.instance.availableForTest = true;
    addTearDown(() => FeedbackService.instance.availableForTest = false);
    // Opened upright, then turned: sideways it opens from Settings.
    _hold(tester, _upright);
    await _open(tester, classic: true);
    await tester.tap(find.byIcon(Icons.feedback_outlined));
    await _settle(tester);
    _hold(tester, _phones[3]);
    await _settle(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 209);
    final field = find.byType(TextField).first;
    await tester.ensureVisible(field);
    await tester.tap(field);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(field).top, lessThan(402 - 209));
    final send = find.text(_l10n(tester).feedbackSendBtn);
    await tester.ensureVisible(send);
    await _settle(tester);
    expect(send.hitTestable(), findsOneWidget);
  });

  group('listen on open', () {
    const smallUpright = (
      name: 'a small Android phone upright',
      size: Size(360, 640),
      insets: EdgeInsets.only(top: 24),
    );
    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('its note leaves the keys free, and its switch fits, in '
          '$locale', (tester) async {
        for (final device in [smallUpright, ..._phones.take(2)]) {
          for (final classic in [false, true]) {
            final where = '${device.name}, classic: $classic';
            _hold(tester, device);
            final tuner = await _open(
              tester,
              classic: classic,
              locale: locale,
              state: const TunerState(
                selectedHarp: HarpType.leverHarp,
                isListening: true,
                autoStarted: true,
                showTuningReminder: false,
              ),
            );
            tuner.hold(tuner.state.copyWith(listenOnOpenNoteDue: true));
            await _settle(tester);
            expect(tester.takeException(), isNull, reason: where);
            final l10n = _l10n(tester);
            expect(find.text(l10n.listenOnOpenSnack), findsOneWidget);
            final note = _reminder(tester);
            expect(note.top, greaterThan(0), reason: where);
            expect(note.bottom, lessThanOrEqualTo(device.size.height));
            if (!classic) {
              final stop = tester.getRect(
                find.bySemanticsLabel(l10n.tunerStopBtn),
              );
              expect(stop.bottom, lessThanOrEqualTo(note.top), reason: where);
            }

            final button = find.descendant(
              of: find.byType(SnackBar),
              matching: find.text(l10n.settingsTitle),
            );
            await tester.tap(button);
            await _settle(tester);
            await tester.pump(const Duration(seconds: 3));
            expect(tester.takeException(), isNull, reason: where);
            final label = find.text(l10n.settingsListenOnOpenToggle);
            expect(label.hitTestable(), findsOneWidget, reason: where);
            expect(
              tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
              isFalse,
              reason: where,
            );
          }
        }
      });
    }
  });

  testWidgets('the settings sheet uses the height and leaves a strip to close '
      'it', (tester) async {
    for (final device in _phones) {
      _hold(tester, device);
      await _open(tester, classic: false);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await _settle(tester);
      expect(tester.takeException(), isNull, reason: device.name);
      final sheet = tester.getRect(find.byType(BottomSheet));
      expect(sheet.height, greaterThan(device.size.height * 0.75));
      expect(sheet.top, greaterThanOrEqualTo(device.insets.top + 24));
      await tester.tapAt(Offset(device.size.width / 2, sheet.top / 2 + 6));
      await _settle(tester);
      expect(find.byType(BottomSheet), findsNothing, reason: device.name);
    }
  });
}
