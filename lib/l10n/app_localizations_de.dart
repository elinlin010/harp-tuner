// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get tunerTitle => 'STIMMGERÄT';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Keines';

  @override
  String get settingsNoteDisplayLabel => 'Note';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Immer b-Vorzeichen';

  @override
  String get settingsAlwaysShowFlatsHint => 'z.B. B♭ statt A♯';

  @override
  String get settingsShowScientificOctaveToggle =>
      'Wissenschaftliche Oktave zeigen';

  @override
  String get settingsShowScientificOctaveHint => 'z.B. A♭4 statt A♭';

  @override
  String get settingsOctaveNumberLabel => 'Oktavnummer';

  @override
  String get settingsA4CalibLabel => 'A4-Referenz';

  @override
  String get settingsA4CalibStandard => 'Auf 440 Hz zurücksetzen';

  @override
  String get harpTypeLapHarp => 'Schoßharfe';

  @override
  String get harpTypeLapHarpSubtitle => '15 Saiten · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Hakenharfe';

  @override
  String get harpTypeLeverHarpSubtitle => '34 Saiten · A♭1–F6 · Es-Dur';

  @override
  String get harpTypePedalHarp => 'Pedalharfe';

  @override
  String get harpTypePedalHarpSubtitle => '47 Saiten · 7C♭–0G♭ · Flache Lage';

  @override
  String get settingsDarkModeToggle => 'Dunkelmodus';

  @override
  String get settingsThemeLabel => 'Design';

  @override
  String get settingsLanguageLabel => 'Sprache';

  @override
  String get selectYourInstrument => 'Instrument auswählen';

  @override
  String get tunerStartBtn => 'Stimmen starten';

  @override
  String get tunerStopBtn => 'Stopp';

  @override
  String get gaugeListeningMsg => 'Auf Ton hören…';

  @override
  String get gaugeTapToBeginMsg => 'Antippen zum Starten';

  @override
  String get gaugeStaleSemantics => 'Messung veraltet — bitte Ton spielen';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referenz';

  @override
  String get pitchLightFlatLabel => 'Zu tief';

  @override
  String get pitchLightInTuneLabel => 'Gestimmt';

  @override
  String get pitchLightSharpLabel => 'Zu hoch';

  @override
  String get errorMicDeniedTitle => 'Mikrofonzugriff ist aus.';

  @override
  String get errorMicDeniedMsg =>
      'Tippe auf „Einstellungen öffnen“, aktiviere „Mikrofon“, komm zurück und tippe auf „Stimmen starten“.';

  @override
  String get errorMicDeniedBtn => 'Einstellungen öffnen';

  @override
  String get errorMicBusyTitle =>
      'Eine andere App oder ein Anruf nutzt das Mikrofon.';

  @override
  String get errorMicBusyMsg =>
      'Beende den Anruf oder schließe die App und tippe dann auf „Erneut versuchen“.';

  @override
  String get errorMicStartFailedTitle => 'Das Mikrofon konnte nicht starten.';

  @override
  String get errorMicStartFailedMsg =>
      'Schließe andere Apps, die das Mikrofon nutzen, und tippe dann auf „Erneut versuchen“. Passiert das weiterhin, starte Harpie neu.';

  @override
  String get errorMicRetryBtn => 'Erneut versuchen';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count Saiten · $bottomNote–$topNote · Es-Dur';
  }

  @override
  String get settingsLeverStringCountLabel => 'Saitenanzahl';

  @override
  String get settingsLeverLowestLabel => 'Tiefste Saite';

  @override
  String get settingsLeverHighestLabel => 'Höchste Saite';

  @override
  String get settingsLeverRangeLabel => 'Umfang';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count Saiten';
  }

  @override
  String get settingsShowReminderToggle => 'Stimmhinweis';

  @override
  String get settingsShowReminderToggleHint =>
      'Erinnerung, alle Pedale/Haken auf ♭ zu stellen';

  @override
  String get reminderPedalSnack => 'Alle Pedale auf ♭ stellen vor dem Stimmen';

  @override
  String get reminderLeverSnack => 'Alle Haken aushaken vor dem Stimmen';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Deine Lautstärke ist aus. Dreh sie auf, um die Saite zu hören.';

  @override
  String get settingsDisplayLabelInstrument => 'HARFE';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'SAITEN';

  @override
  String get settingsDisplayHarpLever => 'Haken';

  @override
  String get settingsDisplayHarpPedal => 'Pedal';

  @override
  String get settingsFeedbackRow => 'Feedback senden';

  @override
  String get settingsFeedbackRowHint => 'Hilf uns, Harpie zu verbessern';

  @override
  String get settingsShareUsageStats => 'Anonyme Nutzungsstatistik teilen';

  @override
  String get settingsShareUsageStatsHint =>
      'Kein Konto, keine Werbung. Hilft uns, Harpie zu verbessern.';

  @override
  String get usageStatsNoticeTitle => 'Hilf uns, Harpie besser zu machen';

  @override
  String get usageStatsNoticeMsg =>
      'Deine Nutzungsstatistik zeigt uns, welche Funktionen du nutzt und wo das Stimmen hakt, damit wir Harpie für alle Musiker besser machen können. Nie dein Ton, kein Konto, keine Werbe-ID. Ausschalten kannst du sie jederzeit in den Einstellungen.';

  @override
  String get usageStatsNoticeKeepBtn => 'Einverstanden';

  @override
  String get usageStatsNoticeSettingsBtn => 'Zu den Einstellungen';

  @override
  String get feedbackTitle => 'Feedback senden';

  @override
  String get feedbackHint => 'Was funktioniert? Was nicht?';

  @override
  String get feedbackSendBtn => 'Senden';

  @override
  String get feedbackCancelBtn => 'Abbrechen';

  @override
  String get feedbackThanks => 'Danke – wir lesen jede Nachricht.';

  @override
  String get feedbackError => 'Senden fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get feedbackTroubleTitle => 'Probleme beim Stimmen?';

  @override
  String get feedbackTroubleBtn => 'Sag es uns';

  @override
  String get feedbackRatingQuestion => 'Wie gut funktioniert Harpie für dich?';

  @override
  String get feedbackRatingLoveIt => 'Super';

  @override
  String get feedbackRatingFine => 'Ganz okay';

  @override
  String get feedbackRatingNeedsWork => 'Verbesserungswürdig';

  @override
  String get feedbackRatingFrustrating => 'Frustrierend';

  @override
  String get settingsLayoutLabel => 'Layout';

  @override
  String get layoutNameClassic => 'Klassisch';

  @override
  String get layoutNameDevice => 'Stimmgerät';

  @override
  String get layoutOfferTitle => 'Das neue Layout ist da';

  @override
  String get layoutOfferMsg =>
      'Zeiger, Stimmlichter und eine große Starttaste – wie ein echtes Stimmgerät. Tippe auf eine Saite, um sie zu hören.';

  @override
  String get layoutOfferTryBtn => 'Ausprobieren';

  @override
  String get layoutOfferNotNowBtn => 'Vielleicht später';

  @override
  String get layoutLaterSnack =>
      'Das neue Layout findest du jederzeit in den Einstellungen.';

  @override
  String get layoutSwitchedSnack =>
      'Neues Layout aktiviert. Du kannst jederzeit in den Einstellungen zurückwechseln.';

  @override
  String get layoutSwitchBackBtn => 'Zurück';

  @override
  String get deviceIdleMsg => 'Drück die Mikrofontaste zum Starten';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'diese Saite abspielen';

  @override
  String get instrumentQuestionMsg =>
      'Harpie zeigt dir dann die passenden Saiten zum Stimmen.';

  @override
  String get instrumentQuestionOther => 'Anderes Instrument';

  @override
  String get leverSetupTitle => 'Hakenharfe einrichten';

  @override
  String get leverSetupMsg =>
      'Passe Saitenanzahl und Umfang an deine Harfe an.';

  @override
  String get leverSetupDoneBtn => 'Fertig';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Standard verwenden ($count Saiten)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Änderbar mit der Taste $key oder in den Einstellungen.';
  }
}
