// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tunerTitle => 'TUNER';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'None';

  @override
  String get settingsNoteDisplayLabel => 'Note';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Always show flats';

  @override
  String get settingsAlwaysShowFlatsHint => 'e.g. B♭ instead of A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Show scientific octave';

  @override
  String get settingsShowScientificOctaveHint => 'e.g. A♭4 instead of A♭';

  @override
  String get settingsOctaveNumberLabel => 'Octave number';

  @override
  String get settingsA4CalibLabel => 'A4 Reference';

  @override
  String get settingsA4CalibStandard => 'Reset to 440 Hz';

  @override
  String get harpTypeLapHarp => 'Lap Harp';

  @override
  String get harpTypeLapHarpSubtitle => '15 strings · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Lever Harp';

  @override
  String get harpTypeLeverHarpSubtitle => '34 strings · A♭1–F6 · E♭ maj';

  @override
  String get harpTypePedalHarp => 'Pedal Harp';

  @override
  String get harpTypePedalHarpSubtitle => '47 strings · 7C♭–0G♭ · flat pos.';

  @override
  String get settingsDarkModeToggle => 'Dark mode';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get selectYourInstrument => 'Select your instrument';

  @override
  String get tunerStartBtn => 'Start Tuning';

  @override
  String get tunerStopBtn => 'Stop';

  @override
  String get gaugeListeningMsg => 'Listening for a note…';

  @override
  String get gaugeTapToBeginMsg => 'Tap Start Tuning to begin';

  @override
  String get gaugeStaleSemantics => 'Tuner reading stale — play a note';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Reference';

  @override
  String get pitchLightFlatLabel => 'Flat';

  @override
  String get pitchLightInTuneLabel => 'In Tune';

  @override
  String get pitchLightSharpLabel => 'Sharp';

  @override
  String get errorMicDeniedTitle => 'Microphone access is off.';

  @override
  String get errorMicDeniedMsg =>
      'Tap Open Settings, turn on Microphone, then come back and tap Start Tuning.';

  @override
  String get errorMicDeniedBtn => 'Open Settings';

  @override
  String get errorMicBusyTitle =>
      'Another app or a call is using the microphone.';

  @override
  String get errorMicBusyMsg =>
      'End the call or close the app, then tap Try Again.';

  @override
  String get errorMicStartFailedTitle => 'The microphone couldn\'t start.';

  @override
  String get errorMicStartFailedMsg =>
      'Close other apps that use the microphone, then tap Try Again. If it keeps happening, restart Harpie.';

  @override
  String get errorMicRetryBtn => 'Try Again';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count strings · $bottomNote–$topNote · E♭ maj';
  }

  @override
  String get settingsLeverStringCountLabel => 'String count';

  @override
  String get settingsLeverLowestLabel => 'Lowest string';

  @override
  String get settingsLeverHighestLabel => 'Highest string';

  @override
  String get settingsLeverRangeLabel => 'Range';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count strings';
  }

  @override
  String get settingsShowReminderToggle => 'Tuning Reminder';

  @override
  String get settingsShowReminderToggleHint =>
      'Reminder to set all pedals/levers to flat';

  @override
  String get reminderPedalSnack => 'Set all pedals to flat before tuning';

  @override
  String get reminderLeverSnack => 'Disengage all levers before tuning';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Your volume is off. Turn it up to hear the string.';

  @override
  String get settingsDisplayLabelInstrument => 'HARP';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'STRINGS';

  @override
  String get settingsDisplayHarpLever => 'Lever';

  @override
  String get settingsDisplayHarpPedal => 'Pedal';

  @override
  String get settingsFeedbackRow => 'Send feedback';

  @override
  String get settingsFeedbackRowHint => 'Help us improve Harpie';

  @override
  String get settingsShareUsageStats => 'Share anonymous usage stats';

  @override
  String get settingsShareUsageStatsHint =>
      'No account, no ads. Helps us improve Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Help us make Harpie better';

  @override
  String get usageStatsNoticeMsg =>
      'Sharing usage stats shows us which features you use and where tuning gets tricky, so we can make Harpie better for every musician. Never your audio, no account, no advertising ID. You can turn it off anytime in Settings.';

  @override
  String get usageStatsNoticeKeepBtn => 'I agree';

  @override
  String get usageStatsNoticeSettingsBtn => 'Go to Settings';

  @override
  String get feedbackTitle => 'Send feedback';

  @override
  String get feedbackHint => 'What\'s working? What isn\'t?';

  @override
  String get feedbackSendBtn => 'Send';

  @override
  String get feedbackCancelBtn => 'Cancel';

  @override
  String get feedbackThanks => 'Thanks — we read every message.';

  @override
  String get feedbackError => 'Couldn\'t send. Please try again.';

  @override
  String get feedbackTroubleTitle => 'Having trouble tuning?';

  @override
  String get feedbackTroubleBtn => 'Tell us';

  @override
  String get feedbackRatingQuestion => 'How\'s Harpie working for you?';

  @override
  String get feedbackRatingLoveIt => 'Love it';

  @override
  String get feedbackRatingFine => 'It\'s fine';

  @override
  String get feedbackRatingNeedsWork => 'Needs work';

  @override
  String get feedbackRatingFrustrating => 'Frustrating';

  @override
  String get settingsLayoutLabel => 'Layout';

  @override
  String get layoutNameClassic => 'Classic';

  @override
  String get layoutNameDevice => 'Tuner';

  @override
  String get layoutOfferTitle => 'Meet the new layout';

  @override
  String get layoutOfferMsg =>
      'Needle, tuning lights and one big Start key. Just like a real tuner. Tap any string to hear it.';

  @override
  String get layoutOfferTryBtn => 'Try it';

  @override
  String get layoutOfferNotNowBtn => 'Maybe later';

  @override
  String get layoutLaterSnack =>
      'Changed your mind? Pick the new layout anytime in Settings.';

  @override
  String get layoutSwitchedSnack =>
      'Switched to the new layout. You can switch back anytime in Settings.';

  @override
  String get layoutSwitchBackBtn => 'Switch back';

  @override
  String get deviceIdleMsg => 'Press the mic key to start';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'play this string';

  @override
  String get instrumentQuestionMsg =>
      'Harpie will show the right strings to tune.';

  @override
  String get instrumentQuestionOther => 'Another instrument';

  @override
  String get leverSetupTitle => 'Set up your lever harp';

  @override
  String get leverSetupMsg => 'Match the string count and range to your harp.';

  @override
  String get leverSetupDoneBtn => 'Done';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Use default ($count strings)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Change your instrument anytime with the $key key or in Settings.';
  }
}
