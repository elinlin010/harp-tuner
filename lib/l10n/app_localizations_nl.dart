// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get tunerTitle => 'STEMAPPARAAT';

  @override
  String get settingsTitle => 'Instellingen';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Geen';

  @override
  String get settingsNoteDisplayLabel => 'Noot';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Altijd mollen tonen';

  @override
  String get settingsAlwaysShowFlatsHint => 'bijv. B♭ in plaats van A♯';

  @override
  String get settingsShowScientificOctaveToggle =>
      'Wetenschappelijk octaaf tonen';

  @override
  String get settingsShowScientificOctaveHint => 'bijv. A♭4 in plaats van A♭';

  @override
  String get settingsOctaveNumberLabel => 'Octaafnummer';

  @override
  String get settingsA4CalibLabel => 'A4-referentie';

  @override
  String get settingsA4CalibStandard => 'Terug naar 440 Hz';

  @override
  String get harpTypeLapHarp => 'Schootharp';

  @override
  String get harpTypeLapHarpSubtitle => '15 snaren · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Hendelharp';

  @override
  String get harpTypeLeverHarpSubtitle => '34 snaren · A♭1–F6 · Es gr.';

  @override
  String get harpTypePedalHarp => 'Pedaalharp';

  @override
  String get harpTypePedalHarpSubtitle => '47 snaren · 7C♭–0G♭ · alle mol';

  @override
  String get settingsDarkModeToggle => 'Donkere modus';

  @override
  String get settingsThemeLabel => 'Thema';

  @override
  String get settingsLanguageLabel => 'Taal';

  @override
  String get selectYourInstrument => 'Kies je instrument';

  @override
  String get tunerStartBtn => 'Stemmen';

  @override
  String get tunerStopBtn => 'Stop';

  @override
  String get gaugeListeningMsg => 'Luistert naar een noot…';

  @override
  String get gaugeTapToBeginMsg => 'Tik op Stemmen om te beginnen';

  @override
  String get gaugeStaleSemantics => 'Meting verouderd — speel een noot';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referentie';

  @override
  String get pitchLightFlatLabel => 'Te laag';

  @override
  String get pitchLightInTuneLabel => 'Zuiver';

  @override
  String get pitchLightSharpLabel => 'Te hoog';

  @override
  String get errorMicDeniedTitle => 'Microfoontoegang staat uit.';

  @override
  String get errorMicDeniedMsg =>
      'Tik op Open Instellingen, zet Microfoon aan, kom terug en tik op Stemmen.';

  @override
  String get errorMicDeniedBtn => 'Open Instellingen';

  @override
  String get errorMicBusyTitle =>
      'Een andere app of een gesprek gebruikt de microfoon.';

  @override
  String get errorMicBusyMsg =>
      'Beëindig het gesprek of sluit de app en tik op Opnieuw.';

  @override
  String get errorMicStartFailedTitle => 'De microfoon kon niet starten.';

  @override
  String get errorMicStartFailedMsg =>
      'Sluit andere apps die de microfoon gebruiken en tik op Opnieuw. Blijft het gebeuren, herstart Harpie dan.';

  @override
  String get errorMicRetryBtn => 'Opnieuw';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count snaren · $bottomNote–$topNote · Es gr.';
  }

  @override
  String get settingsLeverStringCountLabel => 'Aantal snaren';

  @override
  String get settingsLeverLowestLabel => 'Laagste snaar';

  @override
  String get settingsLeverHighestLabel => 'Hoogste snaar';

  @override
  String get settingsLeverRangeLabel => 'Bereik';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count snaren';
  }

  @override
  String get settingsShowReminderToggle => 'Stemherinnering';

  @override
  String get settingsShowReminderToggleHint =>
      'Herinnering om alle pedalen/hendels op mol te zetten';

  @override
  String get reminderPedalSnack => 'Zet alle pedalen op mol voor het stemmen';

  @override
  String get reminderLeverSnack => 'Zet alle hendels los voor het stemmen';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Je volume staat uit. Zet het harder om de snaar te horen.';

  @override
  String get settingsDisplayLabelInstrument => 'HARP';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'SNAREN';

  @override
  String get settingsDisplayHarpLever => 'Hendel';

  @override
  String get settingsDisplayHarpPedal => 'Pedaal';

  @override
  String get settingsFeedbackRow => 'Feedback sturen';

  @override
  String get settingsFeedbackRowHint => 'Help ons Harpie te verbeteren';

  @override
  String get settingsShareUsageStats => 'Anonieme gebruiksstatistieken delen';

  @override
  String get settingsShareUsageStatsHint =>
      'Geen account, geen advertenties. Helpt ons Harpie te verbeteren.';

  @override
  String get usageStatsNoticeTitle => 'Help ons Harpie beter te maken';

  @override
  String get usageStatsNoticeMsg =>
      'Gebruiksstatistieken laten ons zien welke functies je gebruikt en waar het stemmen lastig wordt, zodat we Harpie beter kunnen maken voor elke muzikant. Nooit je audio, geen account, geen advertentie-ID. Je kunt het altijd uitzetten in Instellingen.';

  @override
  String get usageStatsNoticeKeepBtn => 'Akkoord';

  @override
  String get usageStatsNoticeSettingsBtn => 'Naar Instellingen';

  @override
  String get feedbackTitle => 'Feedback sturen';

  @override
  String get feedbackHint => 'Wat werkt er? Wat niet?';

  @override
  String get feedbackSendBtn => 'Versturen';

  @override
  String get feedbackCancelBtn => 'Annuleren';

  @override
  String get feedbackThanks => 'Bedankt — we lezen elk bericht.';

  @override
  String get feedbackError => 'Versturen mislukt. Probeer het opnieuw.';

  @override
  String get feedbackTroubleTitle => 'Moeite met stemmen?';

  @override
  String get feedbackTroubleBtn => 'Laat het weten';

  @override
  String get feedbackRatingQuestion => 'Hoe bevalt Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Geweldig';

  @override
  String get feedbackRatingFine => 'Prima';

  @override
  String get feedbackRatingNeedsWork => 'Kan beter';

  @override
  String get feedbackRatingFrustrating => 'Frustrerend';

  @override
  String get settingsLayoutLabel => 'Weergave';

  @override
  String get layoutNameClassic => 'Klassiek';

  @override
  String get layoutNameDevice => 'Stemapparaat';

  @override
  String get layoutOfferTitle => 'Maak kennis met de nieuwe weergave';

  @override
  String get layoutOfferMsg =>
      'Naald, stemlampjes en één grote starttoets: net een echt stemapparaat. Tik op een snaar om hem te horen.';

  @override
  String get layoutOfferTryBtn => 'Proberen';

  @override
  String get layoutOfferNotNowBtn => 'Misschien later';

  @override
  String get layoutLaterSnack =>
      'De nieuwe weergave staat altijd klaar in Instellingen.';

  @override
  String get layoutSwitchedSnack =>
      'Nieuwe weergave aan. Je kunt altijd terug via Instellingen.';

  @override
  String get layoutSwitchBackBtn => 'Terug';

  @override
  String get deviceIdleMsg => 'Druk op de microfoontoets om te beginnen';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'deze snaar afspelen';

  @override
  String get instrumentQuestionMsg =>
      'Harpie toont dan de juiste snaren om te stemmen.';

  @override
  String get instrumentQuestionOther => 'Ander instrument';

  @override
  String get leverSetupTitle => 'Stel je hendelharp in';

  @override
  String get leverSetupMsg =>
      'Stel het aantal snaren en het bereik van je harp in.';

  @override
  String get leverSetupDoneBtn => 'Klaar';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Standaard gebruiken ($count snaren)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Altijd te wijzigen met de toets $key of in Instellingen.';
  }
}
