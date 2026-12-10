// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class AppLocalizationsSv extends AppLocalizations {
  AppLocalizationsSv([String locale = 'sv']) : super(locale);

  @override
  String get tunerTitle => 'STÄMAPPARAT';

  @override
  String get settingsTitle => 'Inställningar';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Inget';

  @override
  String get settingsNoteDisplayLabel => 'Ton';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Visa alltid b-förtecken';

  @override
  String get settingsAlwaysShowFlatsHint => 't.ex. B♭ i stället för A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Visa oktavnummer';

  @override
  String get settingsShowScientificOctaveHint => 't.ex. A♭4 i stället för A♭';

  @override
  String get settingsOctaveNumberLabel => 'Oktavnummer';

  @override
  String get settingsA4CalibLabel => 'A4-referens';

  @override
  String get settingsA4CalibStandard => 'Återställ till 440 Hz';

  @override
  String get harpTypeLapHarp => 'Knäharpa';

  @override
  String get harpTypeLapHarpSubtitle => '15 strängar · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Spakharpa';

  @override
  String get harpTypeLeverHarpSubtitle => '34 strängar · A♭1–F6 · E♭-dur';

  @override
  String get harpTypePedalHarp => 'Pedalharpa';

  @override
  String get harpTypePedalHarpSubtitle => '47 strängar · 7C♭–0G♭ · b-läge';

  @override
  String get settingsDarkModeToggle => 'Mörkt läge';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsLanguageLabel => 'Språk';

  @override
  String get selectYourInstrument => 'Välj ditt instrument';

  @override
  String get tunerStartBtn => 'Börja stämma';

  @override
  String get tunerStopBtn => 'Stopp';

  @override
  String get gaugeListeningMsg => 'Lyssnar efter en ton…';

  @override
  String get gaugeTapToBeginMsg => 'Tryck på Börja stämma';

  @override
  String get gaugeStaleSemantics =>
      'Stämapparatens värde är gammalt – spela en ton';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referens';

  @override
  String get referenceTapHint =>
      'Tryck på en sträng för att höra den och stämma efter den';

  @override
  String get pitchLightFlatLabel => 'För låg';

  @override
  String get pitchLightInTuneLabel => 'Stämd';

  @override
  String get pitchLightSharpLabel => 'För hög';

  @override
  String get errorMicDeniedTitle => 'Mikrofonåtkomst är avstängd.';

  @override
  String get errorMicDeniedMsg =>
      'Tryck på Öppna inställningar, slå på Mikrofon, kom sedan tillbaka och tryck på Börja stämma.';

  @override
  String get errorMicDeniedBtn => 'Öppna inställningar';

  @override
  String get errorMicBusyTitle =>
      'En annan app eller ett samtal använder mikrofonen.';

  @override
  String get errorMicBusyMsg =>
      'Avsluta samtalet eller stäng appen och tryck sedan på Försök igen.';

  @override
  String get errorMicStartFailedTitle => 'Mikrofonen kunde inte starta.';

  @override
  String get errorMicStartFailedMsg =>
      'Stäng andra appar som använder mikrofonen och tryck sedan på Försök igen. Om det fortsätter, starta om Harpie.';

  @override
  String get errorMicRetryBtn => 'Försök igen';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count strängar · $bottomNote–$topNote · E♭-dur';
  }

  @override
  String get settingsLeverStringCountLabel => 'Antal strängar';

  @override
  String get settingsLeverLowestLabel => 'Lägsta sträng';

  @override
  String get settingsLeverHighestLabel => 'Högsta sträng';

  @override
  String get settingsLeverRangeLabel => 'Omfång';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count strängar';
  }

  @override
  String get settingsShowReminderToggle => 'Stämpåminnelse';

  @override
  String get settingsShowReminderToggleHint =>
      'Påminner om att sätta alla pedaler/spakar i b-läge';

  @override
  String get reminderPedalSnack =>
      'Sätt alla pedaler i b-läge innan du stämmer';

  @override
  String get reminderLeverSnack => 'Fäll upp alla spakar innan du stämmer';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Volymen är avstängd. Höj den för att höra strängen.';

  @override
  String get settingsDisplayLabelInstrument => 'HARPA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'STRÄNGAR';

  @override
  String get settingsDisplayHarpLever => 'Spak';

  @override
  String get settingsDisplayHarpPedal => 'Pedal';

  @override
  String get settingsFeedbackRow => 'Skicka feedback';

  @override
  String get settingsFeedbackRowHint => 'Hjälp oss att förbättra Harpie';

  @override
  String get settingsShareUsageStats => 'Dela anonym användningsstatistik';

  @override
  String get settingsShareUsageStatsHint =>
      'Inget konto, inga annonser. Hjälper oss att förbättra Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Hjälp oss att göra Harpie bättre';

  @override
  String get usageStatsNoticeMsg =>
      'Användningsstatistik visar oss vilka funktioner du använder och var stämningen blir knepig, så att vi kan göra Harpie bättre för alla musiker. Aldrig ditt ljud, inget konto, inget annons-ID. Du kan stänga av det när som helst i Inställningar.';

  @override
  String get usageStatsNoticeKeepBtn => 'Jag godkänner';

  @override
  String get usageStatsNoticeSettingsBtn => 'Gå till Inställningar';

  @override
  String get feedbackTitle => 'Skicka feedback';

  @override
  String get feedbackHint => 'Vad fungerar? Vad fungerar inte?';

  @override
  String get feedbackSendBtn => 'Skicka';

  @override
  String get feedbackCancelBtn => 'Avbryt';

  @override
  String get feedbackThanks => 'Tack – vi läser varje meddelande.';

  @override
  String get feedbackError => 'Kunde inte skicka. Försök igen.';

  @override
  String get feedbackTroubleTitle => 'Problem med stämningen?';

  @override
  String get feedbackTroubleBtn => 'Berätta';

  @override
  String get feedbackRatingQuestion => 'Hur fungerar Harpie för dig?';

  @override
  String get feedbackRatingLoveIt => 'Älskar den';

  @override
  String get feedbackRatingFine => 'Den är okej';

  @override
  String get feedbackRatingNeedsWork => 'Kan bli bättre';

  @override
  String get feedbackRatingFrustrating => 'Frustrerande';

  @override
  String get settingsDeviceLayoutToggle => 'Apparatlayout';

  @override
  String get settingsDeviceLayoutHint => 'Ser ut som en handhållen stämapparat';

  @override
  String get layoutOfferTitle => 'Testa den nya layouten?';

  @override
  String get layoutOfferMsg =>
      'Harpie kan nu se ut som en handhållen stämapparat, med visarskärm, stämlampor och två stora knappar. Ditt tema och dina inställningar är oförändrade.';

  @override
  String get layoutOfferTryBtn => 'Testa';

  @override
  String get layoutOfferNotNowBtn => 'Inte nu';

  @override
  String get layoutLaterTitle => 'Testa när du vill';

  @override
  String layoutLaterMsg(String section, String setting) {
    return 'Du kan byta till den nya layouten när som helst i Inställningar › $section › $setting.';
  }

  @override
  String get layoutLaterOkBtn => 'Uppfattat';

  @override
  String get deviceIdleMsg => 'Tryck på mikrofonknappen för att börja';

  @override
  String get deviceAnnAuto => 'AUTO';

  @override
  String get deviceAnnRef => 'REF';

  @override
  String deviceAnnLever(int count) {
    return 'SPAK $count';
  }

  @override
  String get deviceAnnPedal => 'PEDAL';

  @override
  String get deviceAnnChromatic => 'KROMATISK';

  @override
  String deviceAnnA4(int hz) {
    return 'A4 $hz';
  }

  @override
  String deviceHz(String hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get deviceReferenceKey => 'Referenstoner';
}
