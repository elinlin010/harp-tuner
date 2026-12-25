// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get tunerTitle => 'ACCORDATORE';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsInstrumentLabel => 'Strumento';

  @override
  String get settingsInstrumentNone => 'Nessuno';

  @override
  String get settingsNoteDisplayLabel => 'Nota';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Mostra sempre i bemolle';

  @override
  String get settingsAlwaysShowFlatsHint => 'es. B♭ invece di A♯';

  @override
  String get settingsShowScientificOctaveToggle =>
      'Mostra l\'ottava scientifica';

  @override
  String get settingsShowScientificOctaveHint => 'es. A♭4 invece di A♭';

  @override
  String get settingsOctaveNumberLabel => 'Numero di ottava';

  @override
  String get settingsA4CalibLabel => 'Riferimento A4';

  @override
  String get settingsA4CalibStandard => 'Ripristina a 440 Hz';

  @override
  String get harpTypeLapHarp => 'Arpa da grembo';

  @override
  String get harpTypeLapHarpSubtitle => '15 corde · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Arpa celtica';

  @override
  String get harpTypeLeverHarpSubtitle => '34 corde · A♭1–F6 · Mi♭ mag';

  @override
  String get harpTypePedalHarp => 'Arpa a pedali';

  @override
  String get harpTypePedalHarpSubtitle => '47 corde · 7C♭–0G♭ · pos. bemolli';

  @override
  String get settingsDarkModeToggle => 'Modalità scura';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsLanguageLabel => 'Lingua';

  @override
  String get selectYourInstrument => 'Seleziona lo strumento';

  @override
  String get tunerStartBtn => 'Inizia accordatura';

  @override
  String get tunerStopBtn => 'Ferma';

  @override
  String get gaugeListeningMsg => 'In ascolto di una nota…';

  @override
  String get gaugeTapToBeginMsg => 'Tocca per iniziare';

  @override
  String get gaugeStaleSemantics => 'Lettura scaduta — suona una nota';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Riferimento';

  @override
  String get pitchLightFlatLabel => 'Basso';

  @override
  String get pitchLightInTuneLabel => 'Intonato';

  @override
  String get pitchLightSharpLabel => 'Alto';

  @override
  String get errorMicDeniedTitle => 'L\'accesso al microfono è disattivato.';

  @override
  String get errorMicDeniedMsg =>
      'Tocca «Apri impostazioni», attiva «Microfono», poi torna qui e tocca «Inizia accordatura».';

  @override
  String get errorMicDeniedBtn => 'Apri impostazioni';

  @override
  String get errorMicBusyTitle =>
      'Un\'altra app o una chiamata sta usando il microfono.';

  @override
  String get errorMicBusyMsg =>
      'Termina la chiamata o chiudi l\'app, poi tocca «Riprova».';

  @override
  String get errorMicStartFailedTitle => 'Impossibile avviare il microfono.';

  @override
  String get errorMicStartFailedMsg =>
      'Chiudi le altre app che usano il microfono, poi tocca «Riprova». Se il problema persiste, riavvia Harpie.';

  @override
  String get errorMicRetryBtn => 'Riprova';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count corde · $bottomNote–$topNote · Mi♭ mag';
  }

  @override
  String get settingsLeverStringCountLabel => 'Corde';

  @override
  String get settingsLeverLowestLabel => 'Corda più grave';

  @override
  String get settingsLeverHighestLabel => 'Corda più acuta';

  @override
  String get settingsLeverRangeLabel => 'Ambito';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count corde';
  }

  @override
  String get settingsShowReminderToggle => 'Promemoria accordatura';

  @override
  String get settingsShowReminderToggleHint =>
      'Promemoria per mettere tutti i pedali/leve in ♭';

  @override
  String get reminderPedalSnack => 'Pedali in ♭ prima di accordare';

  @override
  String get reminderLeverSnack => 'Disattiva le leve prima di accordare';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Il volume è a zero. Alzalo per sentire la corda.';

  @override
  String get settingsDisplayLabelInstrument => 'ARPA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'CORDE';

  @override
  String get settingsDisplayHarpLever => 'Celtica';

  @override
  String get settingsDisplayHarpPedal => 'A pedali';

  @override
  String get settingsFeedbackRow => 'Invia feedback';

  @override
  String get settingsFeedbackRowHint => 'Aiutaci a migliorare Harpie';

  @override
  String get settingsShareUsageStats => 'Condividi statistiche anonime';

  @override
  String get settingsShareUsageStatsHint =>
      'Nessun account, nessuna pubblicità. Ci aiuta a migliorare Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Aiutaci a migliorare Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Le statistiche d\'uso ci mostrano quali funzioni usi e dove l\'accordatura si complica, così possiamo rendere Harpie migliore per ogni musicista. Mai il tuo audio, nessun account, nessun ID pubblicitario. Puoi disattivarle quando vuoi nelle Impostazioni.';

  @override
  String get usageStatsNoticeKeepBtn => 'Accetto';

  @override
  String get usageStatsNoticeSettingsBtn => 'Vai alle Impostazioni';

  @override
  String get feedbackTitle => 'Invia feedback';

  @override
  String get feedbackHint => 'Cosa funziona? Cosa no?';

  @override
  String get feedbackSendBtn => 'Invia';

  @override
  String get feedbackCancelBtn => 'Annulla';

  @override
  String get feedbackThanks => 'Grazie — leggiamo ogni messaggio.';

  @override
  String get feedbackError => 'Invio non riuscito. Riprova.';

  @override
  String get feedbackTroubleTitle => 'Problemi con l\'accordatura?';

  @override
  String get feedbackTroubleBtn => 'Dillo a noi';

  @override
  String get feedbackRatingQuestion => 'Come ti trovi con Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Lo adoro';

  @override
  String get feedbackRatingFine => 'Va bene';

  @override
  String get feedbackRatingNeedsWork => 'Da migliorare';

  @override
  String get feedbackRatingFrustrating => 'Frustrante';

  @override
  String get settingsLayoutLabel => 'Layout';

  @override
  String get layoutNameClassic => 'Classico';

  @override
  String get layoutNameDevice => 'Accordatore';

  @override
  String get layoutOfferTitle => 'Ecco il nuovo layout';

  @override
  String get layoutOfferMsg =>
      'Ago, spie di intonazione e un grande tasto di avvio: proprio come un vero accordatore. Tocca una corda per sentirla.';

  @override
  String get layoutOfferTryBtn => 'Prova';

  @override
  String get layoutOfferNotNowBtn => 'Più tardi';

  @override
  String get layoutLaterSnack =>
      'Il nuovo layout ti aspetta in qualsiasi momento in Impostazioni.';

  @override
  String get layoutSwitchedSnack =>
      'Nuovo layout attivo. Puoi tornare indietro in qualsiasi momento da Impostazioni.';

  @override
  String get layoutSwitchBackBtn => 'Torna indietro';

  @override
  String get deviceIdleMsg => 'Premi il tasto microfono per iniziare';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'suonare questa corda';

  @override
  String get instrumentQuestionMsg =>
      'Harpie ti mostrerà le corde giuste da accordare.';

  @override
  String get instrumentQuestionOther => 'Altro strumento';

  @override
  String get leverSetupTitle => 'Configura la tua arpa celtica';

  @override
  String get leverSetupMsg =>
      'Imposta il numero di corde e l\'ambito della tua arpa.';

  @override
  String get leverSetupDoneBtn => 'Fatto';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Usa predefinito ($count corde)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Puoi cambiarlo quando vuoi con il tasto $key o in Impostazioni.';
  }
}
