// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class AppLocalizationsSr extends AppLocalizations {
  AppLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get tunerTitle => 'ŠTIMER';

  @override
  String get settingsTitle => 'Podešavanja';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Bez instrumenta';

  @override
  String get settingsNoteDisplayLabel => 'Nota';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Uvek prikaži snizilice';

  @override
  String get settingsAlwaysShowFlatsHint => 'npr. B♭ umesto A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Prikaži broj oktave';

  @override
  String get settingsShowScientificOctaveHint => 'npr. A♭4 umesto A♭';

  @override
  String get settingsOctaveNumberLabel => 'Broj oktave';

  @override
  String get settingsA4CalibLabel => 'Referenca A4';

  @override
  String get settingsA4CalibStandard => 'Vrati na 440 Hz';

  @override
  String get harpTypeLapHarp => 'Mala harfa';

  @override
  String get harpTypeLapHarpSubtitle => '15 žica · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Harfa sa polugicama';

  @override
  String get harpTypeLeverHarpSubtitle => '34 žice · A♭1–F6 · Es-dur';

  @override
  String get harpTypePedalHarp => 'Pedalna harfa';

  @override
  String get harpTypePedalHarpSubtitle => '47 žica · 7C♭–0G♭ · položaj ♭';

  @override
  String get settingsDarkModeToggle => 'Tamni režim';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsLanguageLabel => 'Jezik';

  @override
  String get selectYourInstrument => 'Izaberite instrument';

  @override
  String get tunerStartBtn => 'Počni štimovanje';

  @override
  String get tunerStopBtn => 'Stop';

  @override
  String get gaugeListeningMsg => 'Slušam ton…';

  @override
  String get gaugeTapToBeginMsg =>
      'Dodirnite „Počni štimovanje” da biste počeli';

  @override
  String get gaugeStaleSemantics => 'Očitavanje je zastarelo — odsvirajte ton';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referenca';

  @override
  String get pitchLightFlatLabel => 'Nisko';

  @override
  String get pitchLightInTuneLabel => 'Čisto';

  @override
  String get pitchLightSharpLabel => 'Visoko';

  @override
  String get errorMicDeniedTitle => 'Pristup mikrofonu je isključen.';

  @override
  String get errorMicDeniedMsg =>
      'Dodirnite „Otvori podešavanja”, uključite mikrofon, vratite se i dodirnite „Počni štimovanje”.';

  @override
  String get errorMicDeniedBtn => 'Otvori podešavanja';

  @override
  String get errorMicBusyTitle =>
      'Mikrofon koristi druga aplikacija ili poziv.';

  @override
  String get errorMicBusyMsg =>
      'Završite poziv ili zatvorite aplikaciju, pa dodirnite „Pokušaj ponovo”.';

  @override
  String get errorMicStartFailedTitle => 'Mikrofon nije mogao da se uključi.';

  @override
  String get errorMicStartFailedMsg =>
      'Zatvorite druge aplikacije koje koriste mikrofon, pa dodirnite „Pokušaj ponovo”. Ako se ponavlja, ponovo pokrenite Harpie.';

  @override
  String get errorMicRetryBtn => 'Pokušaj ponovo';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return 'Žica: $count · $bottomNote–$topNote · Es-dur';
  }

  @override
  String get settingsLeverStringCountLabel => 'Broj žica';

  @override
  String get settingsLeverLowestLabel => 'Najniža žica';

  @override
  String get settingsLeverHighestLabel => 'Najviša žica';

  @override
  String get settingsLeverRangeLabel => 'Opseg';

  @override
  String settingsLeverStringCountValue(int count) {
    return 'Žica: $count';
  }

  @override
  String get settingsShowReminderToggle => 'Podsetnik za štimovanje';

  @override
  String get settingsShowReminderToggleHint =>
      'Podsetnik da sve pedale/polugice postavite na ♭';

  @override
  String get reminderPedalSnack => 'Pre štimovanja postavite sve pedale na ♭';

  @override
  String get reminderLeverSnack => 'Pre štimovanja otpustite sve polugice';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Zvuk je isključen. Pojačajte ga da biste čuli žicu.';

  @override
  String get settingsDisplayLabelInstrument => 'HARFA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'ŽICE';

  @override
  String get settingsDisplayHarpLever => 'Polugice';

  @override
  String get settingsDisplayHarpPedal => 'Pedalna';

  @override
  String get settingsFeedbackRow => 'Pošalji utisak';

  @override
  String get settingsFeedbackRowHint => 'Pomozite nam da poboljšamo Harpie';

  @override
  String get settingsShareUsageStats => 'Deli anonimnu statistiku';

  @override
  String get settingsShareUsageStatsHint =>
      'Bez naloga, bez reklama. Pomaže nam da poboljšamo Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Pomozite nam da poboljšamo Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Statistika korišćenja nam pokazuje koje funkcije koristite i gde je štimovanje teško, kako bismo Harpie učinili boljim za svakog muzičara. Nikada vaš zvuk, bez naloga, bez reklamnog ID-a. Možete je isključiti bilo kada u Podešavanjima.';

  @override
  String get usageStatsNoticeKeepBtn => 'Slažem se';

  @override
  String get usageStatsNoticeSettingsBtn => 'Idi na podešavanja';

  @override
  String get feedbackTitle => 'Pošalji utisak';

  @override
  String get feedbackHint => 'Šta radi dobro? Šta ne radi?';

  @override
  String get feedbackSendBtn => 'Pošalji';

  @override
  String get feedbackCancelBtn => 'Otkaži';

  @override
  String get feedbackThanks => 'Hvala — čitamo svaku poruku.';

  @override
  String get feedbackError => 'Slanje nije uspelo. Pokušajte ponovo.';

  @override
  String get feedbackTroubleTitle => 'Imate problem sa štimovanjem?';

  @override
  String get feedbackTroubleBtn => 'Pišite nam';

  @override
  String get feedbackRatingQuestion => 'Kako vam se sviđa Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Obožavam';

  @override
  String get feedbackRatingFine => 'U redu je';

  @override
  String get feedbackRatingNeedsWork => 'Treba doraditi';

  @override
  String get feedbackRatingFrustrating => 'Frustrira me';

  @override
  String get settingsLayoutLabel => 'Izgled';

  @override
  String get layoutNameClassic => 'Klasičan';

  @override
  String get layoutNameDevice => 'Štimer';

  @override
  String get layoutOfferTitle => 'Upoznajte novi izgled';

  @override
  String get layoutOfferMsg =>
      'Kazaljka, svetla za štimovanje i jedan veliki taster Start – kao pravi štimer. Dodirnite žicu da je čujete.';

  @override
  String get layoutOfferTryBtn => 'Isprobaj';

  @override
  String get layoutOfferNotNowBtn => 'Možda kasnije';

  @override
  String get layoutLaterSnack => 'Novi izgled vas uvek čeka u Podešavanjima.';

  @override
  String get layoutSwitchedSnack =>
      'Novi izgled je uključen. Uvek se možete vratiti u Podešavanjima.';

  @override
  String get layoutSwitchBackBtn => 'Vrati';

  @override
  String get deviceIdleMsg => 'Pritisnite taster mikrofona da počnete';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'odsviraj ovu žicu';

  @override
  String get instrumentQuestionMsg =>
      'Harpie će vam prikazati prave žice za štimovanje.';

  @override
  String get instrumentQuestionOther => 'Drugi instrument';

  @override
  String get leverSetupTitle => 'Podesite harfu sa polugicama';

  @override
  String get leverSetupMsg => 'Uskladite broj žica i opseg sa svojom harfom.';

  @override
  String get leverSetupDoneBtn => 'Gotovo';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Podrazumevano (žica: $count)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Promenite ga bilo kada tasterom $key ili u Podešavanjima.';
  }
}

/// The translations for Serbian, using the Latin script (`sr_Latn`).
class AppLocalizationsSrLatn extends AppLocalizationsSr {
  AppLocalizationsSrLatn() : super('sr_Latn');
}
