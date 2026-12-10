// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get tunerTitle => 'LADIČKA';

  @override
  String get settingsTitle => 'Nastavení';

  @override
  String get settingsInstrumentLabel => 'Nástroj';

  @override
  String get settingsInstrumentNone => 'Žádný';

  @override
  String get settingsNoteDisplayLabel => 'Tón';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Vždy zobrazovat béčka';

  @override
  String get settingsAlwaysShowFlatsHint => 'např. B♭ místo A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Zobrazit číslo oktávy';

  @override
  String get settingsShowScientificOctaveHint => 'např. A♭4 místo A♭';

  @override
  String get settingsOctaveNumberLabel => 'Číslo oktávy';

  @override
  String get settingsA4CalibLabel => 'Ladění A4';

  @override
  String get settingsA4CalibStandard => 'Obnovit na 440 Hz';

  @override
  String get harpTypeLapHarp => 'Malá harfa';

  @override
  String get harpTypeLapHarpSubtitle => '15 strun · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Páčková harfa';

  @override
  String get harpTypeLeverHarpSubtitle => '34 strun · A♭1–F6 · Es dur';

  @override
  String get harpTypePedalHarp => 'Pedálová harfa';

  @override
  String get harpTypePedalHarpSubtitle => '47 strun · 7C♭–0G♭ · pedály nahoře';

  @override
  String get settingsDarkModeToggle => 'Tmavý režim';

  @override
  String get settingsThemeLabel => 'Motiv';

  @override
  String get settingsLanguageLabel => 'Jazyk';

  @override
  String get selectYourInstrument => 'Vyberte svůj nástroj';

  @override
  String get tunerStartBtn => 'Začít ladit';

  @override
  String get tunerStopBtn => 'Stop';

  @override
  String get gaugeListeningMsg => 'Poslouchám tón…';

  @override
  String get gaugeTapToBeginMsg => 'Klepněte na Začít ladit';

  @override
  String get gaugeStaleSemantics => 'Údaj ladičky je zastaralý – zahrajte tón';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referenční';

  @override
  String get referenceTapHint =>
      'Klepnutím na strunu ji uslyšíte a nalaďte se podle ní';

  @override
  String get pitchLightFlatLabel => 'Nízko';

  @override
  String get pitchLightInTuneLabel => 'Naladěno';

  @override
  String get pitchLightSharpLabel => 'Vysoko';

  @override
  String get errorMicDeniedTitle => 'Přístup k mikrofonu je vypnutý.';

  @override
  String get errorMicDeniedMsg =>
      'Klepněte na Otevřít nastavení, zapněte Mikrofon, vraťte se a klepněte na Začít ladit.';

  @override
  String get errorMicDeniedBtn => 'Otevřít nastavení';

  @override
  String get errorMicBusyTitle => 'Mikrofon používá jiná aplikace nebo hovor.';

  @override
  String get errorMicBusyMsg =>
      'Ukončete hovor nebo zavřete aplikaci a klepněte na Zkusit znovu.';

  @override
  String get errorMicStartFailedTitle => 'Mikrofon se nepodařilo spustit.';

  @override
  String get errorMicStartFailedMsg =>
      'Zavřete ostatní aplikace, které používají mikrofon, a klepněte na Zkusit znovu. Pokud se to opakuje, restartujte Harpie.';

  @override
  String get errorMicRetryBtn => 'Zkusit znovu';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count strun · $bottomNote–$topNote · Es dur';
  }

  @override
  String get settingsLeverStringCountLabel => 'Počet strun';

  @override
  String get settingsLeverLowestLabel => 'Nejnižší struna';

  @override
  String get settingsLeverHighestLabel => 'Nejvyšší struna';

  @override
  String get settingsLeverRangeLabel => 'Rozsah';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count strun';
  }

  @override
  String get settingsShowReminderToggle => 'Připomínka ladění';

  @override
  String get settingsShowReminderToggleHint =>
      'Připomene dát pedály i páčky do výchozí polohy';

  @override
  String get reminderPedalSnack =>
      'Před laděním dejte všechny pedály do horní polohy';

  @override
  String get reminderLeverSnack => 'Před laděním uvolněte všechny páčky';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Hlasitost je vypnutá. Zesilte ji, abyste strunu slyšeli.';

  @override
  String get settingsDisplayLabelInstrument => 'HARFA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'STRUNY';

  @override
  String get settingsDisplayHarpLever => 'Páčková';

  @override
  String get settingsDisplayHarpPedal => 'Pedálová';

  @override
  String get settingsFeedbackRow => 'Poslat zpětnou vazbu';

  @override
  String get settingsFeedbackRowHint => 'Pomozte nám vylepšit Harpie';

  @override
  String get settingsShareUsageStats => 'Sdílet anonymní statistiky používání';

  @override
  String get settingsShareUsageStatsHint =>
      'Bez účtu, bez reklam. Pomáhá nám vylepšit Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Pomozte nám vylepšit Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Statistiky používání nám ukazují, které funkce používáte a kde je ladění obtížné, abychom mohli Harpie vylepšit pro všechny hudebníky. Nikdy váš zvuk, žádný účet, žádné reklamní ID. Kdykoli je můžete vypnout v Nastavení.';

  @override
  String get usageStatsNoticeKeepBtn => 'Souhlasím';

  @override
  String get usageStatsNoticeSettingsBtn => 'Přejít do Nastavení';

  @override
  String get feedbackTitle => 'Poslat zpětnou vazbu';

  @override
  String get feedbackHint => 'Co funguje? Co ne?';

  @override
  String get feedbackSendBtn => 'Odeslat';

  @override
  String get feedbackCancelBtn => 'Zrušit';

  @override
  String get feedbackThanks => 'Díky – čteme každou zprávu.';

  @override
  String get feedbackError => 'Odeslání se nezdařilo. Zkuste to prosím znovu.';

  @override
  String get feedbackTroubleTitle => 'Máte potíže s laděním?';

  @override
  String get feedbackTroubleBtn => 'Napište nám';

  @override
  String get feedbackRatingQuestion => 'Jak jste s Harpie spokojeni?';

  @override
  String get feedbackRatingLoveIt => 'Skvělé';

  @override
  String get feedbackRatingFine => 'Ujde to';

  @override
  String get feedbackRatingNeedsWork => 'Chce to zlepšit';

  @override
  String get feedbackRatingFrustrating => 'Frustrující';

  @override
  String get settingsDeviceLayoutToggle => 'Vzhled přístroje';

  @override
  String get settingsDeviceLayoutHint => 'Vypadá jako ruční ladička';

  @override
  String get layoutOfferTitle => 'Vyzkoušet nový vzhled?';

  @override
  String get layoutOfferMsg =>
      'Harpie teď může vypadat jako ruční ladička, s ručičkovým displejem, kontrolkami ladění a dvěma velkými tlačítky. Motiv a nastavení zůstanou beze změny.';

  @override
  String get layoutOfferTryBtn => 'Vyzkoušet';

  @override
  String get layoutOfferNotNowBtn => 'Teď ne';

  @override
  String get layoutLaterTitle => 'Kdykoli později';

  @override
  String layoutLaterMsg(String section, String setting) {
    return 'Na nový vzhled můžete kdykoli přepnout v Nastavení › $section › $setting.';
  }

  @override
  String get layoutLaterOkBtn => 'Rozumím';

  @override
  String get deviceIdleMsg => 'Stiskněte tlačítko mikrofonu';

  @override
  String get deviceAnnAuto => 'AUTO';

  @override
  String get deviceAnnRef => 'REF';

  @override
  String deviceAnnLever(int count) {
    return 'PÁČKY $count';
  }

  @override
  String get deviceAnnPedal => 'PEDÁLY';

  @override
  String get deviceAnnChromatic => 'CHROMATICKÁ';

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
  String get deviceReferenceKey => 'Referenční tóny';
}
