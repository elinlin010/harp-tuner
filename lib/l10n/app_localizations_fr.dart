// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get tunerTitle => 'ACCORDEUR';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsInstrumentLabel => 'Instrument';

  @override
  String get settingsInstrumentNone => 'Aucun';

  @override
  String get settingsNoteDisplayLabel => 'Note';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Toujours en bémol';

  @override
  String get settingsAlwaysShowFlatsHint => 'ex. B♭ au lieu de A♯';

  @override
  String get settingsShowScientificOctaveToggle =>
      'Afficher l\'octave scientifique';

  @override
  String get settingsShowScientificOctaveHint => 'ex. A♭4 au lieu de A♭';

  @override
  String get settingsOctaveNumberLabel => 'Numéro d\'octave';

  @override
  String get settingsA4CalibLabel => 'Référence A4';

  @override
  String get settingsA4CalibStandard => 'Réinitialiser à 440 Hz';

  @override
  String get harpTypeLapHarp => 'Harpe de voyage';

  @override
  String get harpTypeLapHarpSubtitle => '15 cordes · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Harpe celtique';

  @override
  String get harpTypeLeverHarpSubtitle => '34 cordes · A♭1–F6 · Mi♭ maj';

  @override
  String get harpTypePedalHarp => 'Harpe à pédales';

  @override
  String get harpTypePedalHarpSubtitle => '47 cordes · 7C♭–0G♭ · pos. bémols';

  @override
  String get settingsDarkModeToggle => 'Mode sombre';

  @override
  String get settingsThemeLabel => 'Thème';

  @override
  String get settingsLanguageLabel => 'Langue';

  @override
  String get selectYourInstrument => 'Choisissez votre instrument';

  @override
  String get tunerStartBtn => 'Accorder';

  @override
  String get tunerStopBtn => 'Arrêter';

  @override
  String get gaugeListeningMsg => 'Écoute d\'une note…';

  @override
  String get gaugeTapToBeginMsg => 'Appuyez pour commencer';

  @override
  String get gaugeStaleSemantics => 'Lecture expirée — jouez une note';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Référence';

  @override
  String get pitchLightFlatLabel => 'Trop bas';

  @override
  String get pitchLightInTuneLabel => 'Juste';

  @override
  String get pitchLightSharpLabel => 'Trop haut';

  @override
  String get errorMicDeniedTitle => 'L\'accès au microphone est désactivé.';

  @override
  String get errorMicDeniedMsg =>
      'Appuyez sur « Ouvrir les réglages », activez « Micro », puis revenez et appuyez sur « Accorder ».';

  @override
  String get errorMicDeniedBtn => 'Ouvrir les réglages';

  @override
  String get errorMicBusyTitle =>
      'Une autre app ou un appel utilise le microphone.';

  @override
  String get errorMicBusyMsg =>
      'Terminez l\'appel ou fermez l\'app, puis appuyez sur « Réessayer ».';

  @override
  String get errorMicStartFailedTitle => 'Le microphone n\'a pas pu démarrer.';

  @override
  String get errorMicStartFailedMsg =>
      'Fermez les autres apps qui utilisent le microphone, puis appuyez sur « Réessayer ». Si le problème persiste, redémarrez Harpie.';

  @override
  String get errorMicRetryBtn => 'Réessayer';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count cordes · $bottomNote–$topNote · Mi♭ maj';
  }

  @override
  String get settingsLeverStringCountLabel => 'Nombre de cordes';

  @override
  String get settingsLeverLowestLabel => 'Corde la plus grave';

  @override
  String get settingsLeverHighestLabel => 'Corde la plus aiguë';

  @override
  String get settingsLeverRangeLabel => 'Tessiture';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count cordes';
  }

  @override
  String get settingsShowReminderToggle => 'Rappel d\'accord';

  @override
  String get settingsShowReminderToggleHint =>
      'Rappel pour mettre toutes les pédales/leviers en ♭';

  @override
  String get reminderPedalSnack => 'Pédales en ♭ avant d\'accorder';

  @override
  String get reminderLeverSnack => 'Désengager les leviers avant d\'accorder';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Le volume est coupé. Montez-le pour entendre la corde.';

  @override
  String get settingsDisplayLabelInstrument => 'HARPE';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'CORDES';

  @override
  String get settingsDisplayHarpLever => 'Celtique';

  @override
  String get settingsDisplayHarpPedal => 'Pédales';

  @override
  String get settingsFeedbackRow => 'Envoyer un commentaire';

  @override
  String get settingsFeedbackRowHint => 'Aidez-nous à améliorer Harpie';

  @override
  String get settingsShareUsageStats => 'Partager des statistiques anonymes';

  @override
  String get settingsShareUsageStatsHint =>
      'Sans compte ni publicité. Nous aide à améliorer Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Aidez-nous à améliorer Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Vos statistiques d\'usage nous montrent quelles fonctions vous servent et où l\'accordage coince, pour rendre Harpie meilleur pour tous les musiciens. Jamais votre son, ni compte, ni identifiant publicitaire. Vous pouvez les désactiver à tout moment dans les paramètres.';

  @override
  String get usageStatsNoticeKeepBtn => 'J\'accepte';

  @override
  String get usageStatsNoticeSettingsBtn => 'Aller aux paramètres';

  @override
  String get feedbackTitle => 'Envoyer un commentaire';

  @override
  String get feedbackHint =>
      'Qu\'est-ce qui marche ? Qu\'est-ce qui ne marche pas ?';

  @override
  String get feedbackSendBtn => 'Envoyer';

  @override
  String get feedbackCancelBtn => 'Annuler';

  @override
  String get feedbackThanks => 'Merci — nous lisons chaque message.';

  @override
  String get feedbackError => 'Échec de l\'envoi. Veuillez réessayer.';

  @override
  String get feedbackTroubleTitle => 'Des difficultés à accorder ?';

  @override
  String get feedbackTroubleBtn => 'Dites-le-nous';

  @override
  String get feedbackRatingQuestion => 'Harpie vous convient-il ?';

  @override
  String get feedbackRatingLoveIt => 'J\'adore';

  @override
  String get feedbackRatingFine => 'Ça va';

  @override
  String get feedbackRatingNeedsWork => 'À améliorer';

  @override
  String get feedbackRatingFrustrating => 'Frustrant';

  @override
  String get settingsLayoutLabel => 'Présentation';

  @override
  String get layoutNameClassic => 'Classique';

  @override
  String get layoutNameDevice => 'Accordeur';

  @override
  String get layoutOfferTitle => 'Découvrez la nouvelle présentation';

  @override
  String get layoutOfferMsg =>
      'Aiguille, voyants d\'accord et une grande touche de démarrage : comme un vrai accordeur. Touchez une corde pour l\'entendre.';

  @override
  String get layoutOfferTryBtn => 'Essayer';

  @override
  String get layoutOfferNotNowBtn => 'Plus tard';

  @override
  String get layoutLaterSnack =>
      'La nouvelle présentation vous attend à tout moment dans Paramètres.';

  @override
  String get layoutSwitchedSnack =>
      'Nouvelle présentation activée. Vous pouvez revenir en arrière à tout moment dans Paramètres.';

  @override
  String get layoutSwitchBackBtn => 'Revenir';

  @override
  String get deviceIdleMsg => 'Appuyez sur la touche micro pour commencer';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'jouer cette corde';

  @override
  String get instrumentQuestionMsg =>
      'Harpie affichera les bonnes cordes à accorder.';

  @override
  String get instrumentQuestionOther => 'Autre instrument';

  @override
  String get leverSetupTitle => 'Réglez votre harpe celtique';

  @override
  String get leverSetupMsg =>
      'Indiquez le nombre de cordes et la tessiture de votre harpe.';

  @override
  String get leverSetupDoneBtn => 'Terminé';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Réglage par défaut ($count cordes)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Modifiable avec la touche $key ou dans Paramètres.';
  }
}
