// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get tunerTitle => 'STROIK';

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Brak';

  @override
  String get settingsNoteDisplayLabel => 'Nuta';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Zawsze pokazuj bemole';

  @override
  String get settingsAlwaysShowFlatsHint => 'np. B♭ zamiast A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Pokazuj numer oktawy';

  @override
  String get settingsShowScientificOctaveHint => 'np. A♭4 zamiast A♭';

  @override
  String get settingsOctaveNumberLabel => 'Numer oktawy';

  @override
  String get settingsA4CalibLabel => 'Wzorzec A4';

  @override
  String get settingsA4CalibStandard => 'Przywróć 440 Hz';

  @override
  String get harpTypeLapHarp => 'Harfa kolanowa';

  @override
  String get harpTypeLapHarpSubtitle => '15 strun · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Harfa haczykowa';

  @override
  String get harpTypeLeverHarpSubtitle => '34 struny · A♭1–F6 · Es-dur';

  @override
  String get harpTypePedalHarp => 'Harfa pedałowa';

  @override
  String get harpTypePedalHarpSubtitle => '47 strun · 7C♭–0G♭ · pozycja ♭';

  @override
  String get settingsDarkModeToggle => 'Tryb ciemny';

  @override
  String get settingsThemeLabel => 'Motyw';

  @override
  String get settingsLanguageLabel => 'Język';

  @override
  String get selectYourInstrument => 'Wybierz instrument';

  @override
  String get tunerStartBtn => 'Zacznij strojenie';

  @override
  String get tunerStopBtn => 'Stop';

  @override
  String get gaugeListeningMsg => 'Nasłuchuję dźwięku…';

  @override
  String get gaugeTapToBeginMsg => 'Stuknij „Zacznij strojenie”, aby rozpocząć';

  @override
  String get gaugeStaleSemantics => 'Odczyt nieaktualny — zagraj dźwięk';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Wzorzec';

  @override
  String get pitchLightFlatLabel => 'Za nisko';

  @override
  String get pitchLightInTuneLabel => 'Czysto';

  @override
  String get pitchLightSharpLabel => 'Za wysoko';

  @override
  String get errorMicDeniedTitle => 'Dostęp do mikrofonu jest wyłączony.';

  @override
  String get errorMicDeniedMsg =>
      'Stuknij „Otwórz ustawienia”, włącz mikrofon, wróć i stuknij „Zacznij strojenie”.';

  @override
  String get errorMicDeniedBtn => 'Otwórz ustawienia';

  @override
  String get errorMicBusyTitle => 'Mikrofonu używa inna aplikacja lub rozmowa.';

  @override
  String get errorMicBusyMsg =>
      'Zakończ rozmowę lub zamknij aplikację, a potem stuknij „Spróbuj ponownie”.';

  @override
  String get errorMicStartFailedTitle => 'Nie udało się włączyć mikrofonu.';

  @override
  String get errorMicStartFailedMsg =>
      'Zamknij inne aplikacje używające mikrofonu i stuknij „Spróbuj ponownie”. Jeśli to się powtarza, uruchom Harpie ponownie.';

  @override
  String get errorMicRetryBtn => 'Spróbuj ponownie';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return 'Strun: $count · $bottomNote–$topNote · Es-dur';
  }

  @override
  String get settingsLeverStringCountLabel => 'Liczba strun';

  @override
  String get settingsLeverLowestLabel => 'Najniższa struna';

  @override
  String get settingsLeverHighestLabel => 'Najwyższa struna';

  @override
  String get settingsLeverRangeLabel => 'Zakres';

  @override
  String settingsLeverStringCountValue(int count) {
    return 'Strun: $count';
  }

  @override
  String get settingsShowReminderToggle => 'Przypomnienie o strojeniu';

  @override
  String get settingsShowReminderToggleHint =>
      'Przypomnienie, by ustawić pedały/haczyki na ♭';

  @override
  String get reminderPedalSnack =>
      'Przed strojeniem ustaw wszystkie pedały na ♭';

  @override
  String get reminderLeverSnack => 'Przed strojeniem zwolnij wszystkie haczyki';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Dźwięk jest wyciszony. Zwiększ głośność, aby usłyszeć strunę.';

  @override
  String get settingsDisplayLabelInstrument => 'HARFA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'STRUNY';

  @override
  String get settingsDisplayHarpLever => 'Haczykowa';

  @override
  String get settingsDisplayHarpPedal => 'Pedałowa';

  @override
  String get settingsFeedbackRow => 'Wyślij opinię';

  @override
  String get settingsFeedbackRowHint => 'Pomóż nam ulepszyć Harpie';

  @override
  String get settingsShareUsageStats => 'Udostępniaj anonimowe statystyki';

  @override
  String get settingsShareUsageStatsHint =>
      'Bez konta i reklam. Pomaga nam ulepszać Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Pomóż nam ulepszyć Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Statystyki użycia pokazują nam, z których funkcji korzystasz i gdzie strojenie sprawia trudność, dzięki czemu możemy ulepszać Harpie dla każdego muzyka. Nigdy nie zbieramy dźwięku, nie wymagamy konta ani identyfikatora reklamowego. Możesz je wyłączyć w każdej chwili w Ustawieniach.';

  @override
  String get usageStatsNoticeKeepBtn => 'Zgadzam się';

  @override
  String get usageStatsNoticeSettingsBtn => 'Przejdź do ustawień';

  @override
  String get feedbackTitle => 'Wyślij opinię';

  @override
  String get feedbackHint => 'Co działa? A co nie?';

  @override
  String get feedbackSendBtn => 'Wyślij';

  @override
  String get feedbackCancelBtn => 'Anuluj';

  @override
  String get feedbackThanks => 'Dziękujemy — czytamy każdą wiadomość.';

  @override
  String get feedbackError => 'Nie udało się wysłać. Spróbuj ponownie.';

  @override
  String get feedbackTroubleTitle => 'Masz problem ze strojeniem?';

  @override
  String get feedbackTroubleBtn => 'Napisz do nas';

  @override
  String get feedbackRatingQuestion => 'Jak sprawdza się Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Uwielbiam';

  @override
  String get feedbackRatingFine => 'W porządku';

  @override
  String get feedbackRatingNeedsWork => 'Do poprawy';

  @override
  String get feedbackRatingFrustrating => 'Frustrujące';

  @override
  String get settingsLayoutLabel => 'Układ';

  @override
  String get layoutNameClassic => 'Klasyczny';

  @override
  String get layoutNameDevice => 'Stroik';

  @override
  String get layoutOfferTitle => 'Poznaj nowy układ';

  @override
  String get layoutOfferMsg =>
      'Wskazówka, lampki strojenia i jeden duży przycisk Start — jak prawdziwy stroik. Stuknij strunę, aby ją usłyszeć.';

  @override
  String get layoutOfferTryBtn => 'Wypróbuj';

  @override
  String get layoutOfferNotNowBtn => 'Może później';

  @override
  String get layoutLaterSnack => 'Nowy układ czeka na Ciebie w Ustawieniach.';

  @override
  String get layoutSwitchedSnack =>
      'Włączono nowy układ. W każdej chwili możesz wrócić do poprzedniego w Ustawieniach.';

  @override
  String get layoutSwitchBackBtn => 'Przywróć';

  @override
  String get deviceIdleMsg => 'Naciśnij przycisk mikrofonu, aby zacząć';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'zagraj tę strunę';

  @override
  String get instrumentQuestionMsg =>
      'Harpie pokaże właściwe struny do strojenia.';

  @override
  String get instrumentQuestionOther => 'Inny instrument';

  @override
  String get leverSetupTitle => 'Ustaw swoją harfę haczykową';

  @override
  String get leverSetupMsg => 'Dopasuj liczbę strun i zakres do swojej harfy.';

  @override
  String get leverSetupDoneBtn => 'Gotowe';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Ustawienie domyślne (strun: $count)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Zmienisz go w każdej chwili przyciskiem $key lub w Ustawieniach.';
  }
}
