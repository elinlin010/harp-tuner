import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_cs.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_sr.dart';
import 'app_localizations_sv.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('cs'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('nl'),
    Locale('pl'),
    Locale('sr'),
    Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
    Locale('sv'),
    Locale('zh'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @tunerTitle.
  ///
  /// In en, this message translates to:
  /// **'TUNER'**
  String get tunerTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsInstrumentLabel.
  ///
  /// In en, this message translates to:
  /// **'Instrument'**
  String get settingsInstrumentLabel;

  /// No description provided for @settingsInstrumentNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsInstrumentNone;

  /// No description provided for @settingsNoteDisplayLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get settingsNoteDisplayLabel;

  /// No description provided for @settingsAlwaysShowFlatsToggle.
  ///
  /// In en, this message translates to:
  /// **'♭  Always show flats'**
  String get settingsAlwaysShowFlatsToggle;

  /// No description provided for @settingsAlwaysShowFlatsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. B♭ instead of A♯'**
  String get settingsAlwaysShowFlatsHint;

  /// No description provided for @settingsShowScientificOctaveToggle.
  ///
  /// In en, this message translates to:
  /// **'Show scientific octave'**
  String get settingsShowScientificOctaveToggle;

  /// No description provided for @settingsShowScientificOctaveHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. A♭4 instead of A♭'**
  String get settingsShowScientificOctaveHint;

  /// No description provided for @settingsOctaveNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Octave number'**
  String get settingsOctaveNumberLabel;

  /// No description provided for @settingsA4CalibLabel.
  ///
  /// In en, this message translates to:
  /// **'A4 Reference'**
  String get settingsA4CalibLabel;

  /// No description provided for @settingsA4CalibStandard.
  ///
  /// In en, this message translates to:
  /// **'Reset to 440 Hz'**
  String get settingsA4CalibStandard;

  /// No description provided for @harpTypeLapHarp.
  ///
  /// In en, this message translates to:
  /// **'Lap Harp'**
  String get harpTypeLapHarp;

  /// No description provided for @harpTypeLapHarpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'15 strings · C4–C6'**
  String get harpTypeLapHarpSubtitle;

  /// No description provided for @harpTypeLeverHarp.
  ///
  /// In en, this message translates to:
  /// **'Lever Harp'**
  String get harpTypeLeverHarp;

  /// No description provided for @harpTypeLeverHarpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'34 strings · A♭1–F6 · E♭ maj'**
  String get harpTypeLeverHarpSubtitle;

  /// No description provided for @harpTypePedalHarp.
  ///
  /// In en, this message translates to:
  /// **'Pedal Harp'**
  String get harpTypePedalHarp;

  /// No description provided for @harpTypePedalHarpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'47 strings · 7C♭–0G♭ · flat pos.'**
  String get harpTypePedalHarpSubtitle;

  /// No description provided for @settingsDarkModeToggle.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get settingsDarkModeToggle;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeLabel;

  /// No description provided for @settingsLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// No description provided for @selectYourInstrument.
  ///
  /// In en, this message translates to:
  /// **'Select your instrument'**
  String get selectYourInstrument;

  /// No description provided for @tunerStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Start Tuning'**
  String get tunerStartBtn;

  /// No description provided for @tunerStopBtn.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get tunerStopBtn;

  /// No description provided for @gaugeListeningMsg.
  ///
  /// In en, this message translates to:
  /// **'Listening for a note…'**
  String get gaugeListeningMsg;

  /// No description provided for @gaugeTapToBeginMsg.
  ///
  /// In en, this message translates to:
  /// **'Tap Start Tuning to begin'**
  String get gaugeTapToBeginMsg;

  /// No description provided for @gaugeStaleSemantics.
  ///
  /// In en, this message translates to:
  /// **'Tuner reading stale — play a note'**
  String get gaugeStaleSemantics;

  /// No description provided for @modeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get modeAuto;

  /// No description provided for @modeReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get modeReference;

  /// No description provided for @referenceTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a string to hear it and tune to it'**
  String get referenceTapHint;

  /// No description provided for @pitchLightFlatLabel.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get pitchLightFlatLabel;

  /// No description provided for @pitchLightInTuneLabel.
  ///
  /// In en, this message translates to:
  /// **'In Tune'**
  String get pitchLightInTuneLabel;

  /// No description provided for @pitchLightSharpLabel.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get pitchLightSharpLabel;

  /// No description provided for @errorMicDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off.'**
  String get errorMicDeniedTitle;

  /// No description provided for @errorMicDeniedMsg.
  ///
  /// In en, this message translates to:
  /// **'Tap Open Settings, turn on Microphone, then come back and tap Start Tuning.'**
  String get errorMicDeniedMsg;

  /// No description provided for @errorMicDeniedBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get errorMicDeniedBtn;

  /// No description provided for @errorMicBusyTitle.
  ///
  /// In en, this message translates to:
  /// **'Another app or a call is using the microphone.'**
  String get errorMicBusyTitle;

  /// No description provided for @errorMicBusyMsg.
  ///
  /// In en, this message translates to:
  /// **'End the call or close the app, then tap Try Again.'**
  String get errorMicBusyMsg;

  /// No description provided for @errorMicStartFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The microphone couldn\'t start.'**
  String get errorMicStartFailedTitle;

  /// No description provided for @errorMicStartFailedMsg.
  ///
  /// In en, this message translates to:
  /// **'Close other apps that use the microphone, then tap Try Again. If it keeps happening, restart Harpie.'**
  String get errorMicStartFailedMsg;

  /// No description provided for @errorMicRetryBtn.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get errorMicRetryBtn;

  /// No description provided for @harpTypeLeverHarpSubtitleFmt.
  ///
  /// In en, this message translates to:
  /// **'{count} strings · {bottomNote}–{topNote} · E♭ maj'**
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  );

  /// No description provided for @settingsLeverStringCountLabel.
  ///
  /// In en, this message translates to:
  /// **'String count'**
  String get settingsLeverStringCountLabel;

  /// No description provided for @settingsLeverLowestLabel.
  ///
  /// In en, this message translates to:
  /// **'Lowest string'**
  String get settingsLeverLowestLabel;

  /// No description provided for @settingsLeverHighestLabel.
  ///
  /// In en, this message translates to:
  /// **'Highest string'**
  String get settingsLeverHighestLabel;

  /// No description provided for @settingsLeverRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get settingsLeverRangeLabel;

  /// No description provided for @settingsLeverStringCountValue.
  ///
  /// In en, this message translates to:
  /// **'{count} strings'**
  String settingsLeverStringCountValue(int count);

  /// No description provided for @settingsShowReminderToggle.
  ///
  /// In en, this message translates to:
  /// **'Tuning Reminder'**
  String get settingsShowReminderToggle;

  /// No description provided for @settingsShowReminderToggleHint.
  ///
  /// In en, this message translates to:
  /// **'Reminder to set all pedals/levers to flat'**
  String get settingsShowReminderToggleHint;

  /// No description provided for @reminderPedalSnack.
  ///
  /// In en, this message translates to:
  /// **'Set all pedals to flat before tuning'**
  String get reminderPedalSnack;

  /// No description provided for @reminderLeverSnack.
  ///
  /// In en, this message translates to:
  /// **'Disengage all levers before tuning'**
  String get reminderLeverSnack;

  /// No description provided for @reminderDismissBtn.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get reminderDismissBtn;

  /// Floating alert when the user taps a string in reference mode while the device media volume is zero, so the reference tone would be silent.
  ///
  /// In en, this message translates to:
  /// **'Your volume is off. Turn it up to hear the string.'**
  String get volumeOffSnack;

  /// No description provided for @settingsDisplayLabelInstrument.
  ///
  /// In en, this message translates to:
  /// **'HARP'**
  String get settingsDisplayLabelInstrument;

  /// No description provided for @settingsDisplayLabelA4.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get settingsDisplayLabelA4;

  /// No description provided for @settingsDisplayLabelStrings.
  ///
  /// In en, this message translates to:
  /// **'STRINGS'**
  String get settingsDisplayLabelStrings;

  /// No description provided for @settingsDisplayHarpLever.
  ///
  /// In en, this message translates to:
  /// **'Lever'**
  String get settingsDisplayHarpLever;

  /// No description provided for @settingsDisplayHarpPedal.
  ///
  /// In en, this message translates to:
  /// **'Pedal'**
  String get settingsDisplayHarpPedal;

  /// No description provided for @settingsFeedbackRow.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get settingsFeedbackRow;

  /// No description provided for @settingsFeedbackRowHint.
  ///
  /// In en, this message translates to:
  /// **'Help us improve Harpie'**
  String get settingsFeedbackRowHint;

  /// Settings switch: send anonymous usage analytics (Firebase Analytics).
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage stats'**
  String get settingsShareUsageStats;

  /// No description provided for @settingsShareUsageStatsHint.
  ///
  /// In en, this message translates to:
  /// **'No account, no ads. Helps us improve Harpie.'**
  String get settingsShareUsageStatsHint;

  /// Title of the one-time first-launch dialog asking users to keep usage stats (Firebase Analytics) on.
  ///
  /// In en, this message translates to:
  /// **'Help us make Harpie better'**
  String get usageStatsNoticeTitle;

  /// Body of the first-launch usage stats dialog: why sharing helps, what is never shared, where to turn it off.
  ///
  /// In en, this message translates to:
  /// **'Sharing usage stats shows us which features you use and where tuning gets tricky, so we can make Harpie better for every musician. Never your audio, no account, no advertising ID. You can turn it off anytime in Settings.'**
  String get usageStatsNoticeMsg;

  /// Main dialog button: the user agrees to share usage stats and closes the dialog. Never say keep/on: it would reveal the default.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get usageStatsNoticeKeepBtn;

  /// Dialog button: open Settings at the usage stats switch.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings'**
  String get usageStatsNoticeSettingsBtn;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackHint.
  ///
  /// In en, this message translates to:
  /// **'What\'s working? What isn\'t?'**
  String get feedbackHint;

  /// No description provided for @feedbackSendBtn.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedbackSendBtn;

  /// No description provided for @feedbackCancelBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get feedbackCancelBtn;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks — we read every message.'**
  String get feedbackThanks;

  /// No description provided for @feedbackError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send. Please try again.'**
  String get feedbackError;

  /// No description provided for @feedbackTroubleTitle.
  ///
  /// In en, this message translates to:
  /// **'Having trouble tuning?'**
  String get feedbackTroubleTitle;

  /// No description provided for @feedbackTroubleBtn.
  ///
  /// In en, this message translates to:
  /// **'Tell us'**
  String get feedbackTroubleBtn;

  /// No description provided for @feedbackRatingQuestion.
  ///
  /// In en, this message translates to:
  /// **'How\'s Harpie working for you?'**
  String get feedbackRatingQuestion;

  /// No description provided for @feedbackRatingLoveIt.
  ///
  /// In en, this message translates to:
  /// **'Love it'**
  String get feedbackRatingLoveIt;

  /// No description provided for @feedbackRatingFine.
  ///
  /// In en, this message translates to:
  /// **'It\'s fine'**
  String get feedbackRatingFine;

  /// No description provided for @feedbackRatingNeedsWork.
  ///
  /// In en, this message translates to:
  /// **'Needs work'**
  String get feedbackRatingNeedsWork;

  /// No description provided for @feedbackRatingFrustrating.
  ///
  /// In en, this message translates to:
  /// **'Frustrating'**
  String get feedbackRatingFrustrating;

  /// Settings switch (Theme section): draw the tuner as a handheld hardware tuner instead of the classic gauge.
  ///
  /// In en, this message translates to:
  /// **'Device layout'**
  String get settingsDeviceLayoutToggle;

  /// Subtitle under the device layout switch.
  ///
  /// In en, this message translates to:
  /// **'Looks like a handheld tuner'**
  String get settingsDeviceLayoutHint;

  /// Title of the one-time dialog offering the new device layout.
  ///
  /// In en, this message translates to:
  /// **'Try the new layout?'**
  String get layoutOfferTitle;

  /// Body of the device layout offer: what the new layout looks like; nothing else changes.
  ///
  /// In en, this message translates to:
  /// **'Harpie can now look like a handheld tuner, with a needle screen, tuning lights and two big keys. Your theme and settings stay as they are.'**
  String get layoutOfferMsg;

  /// Main button of the layout offer: switch to the device layout now.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get layoutOfferTryBtn;

  /// Quiet button of the layout offer: keep the classic layout.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get layoutOfferNotNowBtn;

  /// Title of the dialog shown after the user declines the layout offer.
  ///
  /// In en, this message translates to:
  /// **'Try it anytime'**
  String get layoutLaterTitle;

  /// Where to find the device layout switch later. section = the Theme section header, setting = the device layout switch label, both as shown in Settings.
  ///
  /// In en, this message translates to:
  /// **'You can switch to the new layout anytime in Settings › {section} › {setting}.'**
  String layoutLaterMsg(String section, String setting);

  /// Closes the 'try it anytime' dialog.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get layoutLaterOkBtn;

  /// Device layout screen text before tuning starts; the mic key is the big left key.
  ///
  /// In en, this message translates to:
  /// **'Press the mic key to start'**
  String get deviceIdleMsg;

  /// Device screen indicator for auto mode. Short caps, like an LCD segment label.
  ///
  /// In en, this message translates to:
  /// **'AUTO'**
  String get deviceAnnAuto;

  /// Device screen indicator for reference mode. Short caps abbreviation of Reference.
  ///
  /// In en, this message translates to:
  /// **'REF'**
  String get deviceAnnRef;

  /// Device screen indicator: lever harp with this many strings. Short caps.
  ///
  /// In en, this message translates to:
  /// **'LEVER {count}'**
  String deviceAnnLever(int count);

  /// Device screen indicator: pedal harp. Short caps.
  ///
  /// In en, this message translates to:
  /// **'PEDAL'**
  String get deviceAnnPedal;

  /// Device screen indicator: no instrument, any note. Short caps.
  ///
  /// In en, this message translates to:
  /// **'CHROMATIC'**
  String get deviceAnnChromatic;

  /// Device screen indicator: the A4 reference pitch in Hz.
  ///
  /// In en, this message translates to:
  /// **'A4 {hz}'**
  String deviceAnnA4(int hz);

  /// Detected frequency under the note on the device screen.
  ///
  /// In en, this message translates to:
  /// **'{hz} Hz'**
  String deviceHz(String hz);

  /// Unit printed on the device screen's needle scale (cents). Short caps.
  ///
  /// In en, this message translates to:
  /// **'CENT'**
  String get deviceScaleUnit;

  /// Brand mark printed on the device case. The app name; keep as is unless the app name is localised.
  ///
  /// In en, this message translates to:
  /// **'HARPIE'**
  String get deviceBrand;

  /// Screen reader label of the device key that turns reference mode (tap a string to hear it) on and off.
  ///
  /// In en, this message translates to:
  /// **'Reference tones'**
  String get deviceReferenceKey;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'cs',
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'nl',
    'pl',
    'sr',
    'sv',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'sr':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppLocalizationsSrLatn();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return AppLocalizationsCs();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'sr':
      return AppLocalizationsSr();
    case 'sv':
      return AppLocalizationsSv();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
