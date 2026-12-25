// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tunerTitle => 'AFINADOR';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsInstrumentLabel => 'Instrumento';

  @override
  String get settingsInstrumentNone => 'Ninguno';

  @override
  String get settingsNoteDisplayLabel => 'Nota';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Mostrar siempre bemoles';

  @override
  String get settingsAlwaysShowFlatsHint => 'p. ej. B♭ en lugar de A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Mostrar octava científica';

  @override
  String get settingsShowScientificOctaveHint => 'p. ej. A♭4 en lugar de A♭';

  @override
  String get settingsOctaveNumberLabel => 'Número de octava';

  @override
  String get settingsA4CalibLabel => 'Referencia A4';

  @override
  String get settingsA4CalibStandard => 'Restablecer a 440 Hz';

  @override
  String get harpTypeLapHarp => 'Arpa de regazo';

  @override
  String get harpTypeLapHarpSubtitle => '15 cuerdas · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Arpa de palancas';

  @override
  String get harpTypeLeverHarpSubtitle => '34 cuerdas · A♭1–F6 · Mi♭ M';

  @override
  String get harpTypePedalHarp => 'Arpa de pedales';

  @override
  String get harpTypePedalHarpSubtitle => '47 cuerdas · 7C♭–0G♭ · pos. bemol';

  @override
  String get settingsDarkModeToggle => 'Modo oscuro';

  @override
  String get settingsThemeLabel => 'Tema';

  @override
  String get settingsLanguageLabel => 'Idioma';

  @override
  String get selectYourInstrument => 'Elige tu instrumento';

  @override
  String get tunerStartBtn => 'Afinar';

  @override
  String get tunerStopBtn => 'Detener';

  @override
  String get gaugeListeningMsg => 'Escuchando una nota…';

  @override
  String get gaugeTapToBeginMsg => 'Toca Afinar para empezar';

  @override
  String get gaugeStaleSemantics => 'Lectura desactualizada — toca una nota';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeReference => 'Referencia';

  @override
  String get pitchLightFlatLabel => 'Bajo';

  @override
  String get pitchLightInTuneLabel => 'Afinado';

  @override
  String get pitchLightSharpLabel => 'Alto';

  @override
  String get errorMicDeniedTitle => 'El acceso al micrófono está desactivado.';

  @override
  String get errorMicDeniedMsg =>
      'Toca Abrir Ajustes, activa el Micrófono, vuelve y toca Afinar.';

  @override
  String get errorMicDeniedBtn => 'Abrir Ajustes';

  @override
  String get errorMicBusyTitle =>
      'Otra app o una llamada está usando el micrófono.';

  @override
  String get errorMicBusyMsg =>
      'Termina la llamada o cierra la app y toca Reintentar.';

  @override
  String get errorMicStartFailedTitle => 'No se pudo iniciar el micrófono.';

  @override
  String get errorMicStartFailedMsg =>
      'Cierra otras apps que usen el micrófono y toca Reintentar. Si sigue pasando, reinicia Harpie.';

  @override
  String get errorMicRetryBtn => 'Reintentar';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count cuerdas · $bottomNote–$topNote · Mi♭ M';
  }

  @override
  String get settingsLeverStringCountLabel => 'Cuerdas';

  @override
  String get settingsLeverLowestLabel => 'Cuerda más grave';

  @override
  String get settingsLeverHighestLabel => 'Cuerda más aguda';

  @override
  String get settingsLeverRangeLabel => 'Registro';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count cuerdas';
  }

  @override
  String get settingsShowReminderToggle => 'Recordatorio de afinación';

  @override
  String get settingsShowReminderToggleHint =>
      'Recordatorio para poner pedales/palancas en bemol';

  @override
  String get reminderPedalSnack =>
      'Pon todos los pedales en bemol antes de afinar';

  @override
  String get reminderLeverSnack => 'Baja todas las palancas antes de afinar';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'El volumen está apagado. Súbelo para oír la cuerda.';

  @override
  String get settingsDisplayLabelInstrument => 'ARPA';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'CUERDAS';

  @override
  String get settingsDisplayHarpLever => 'Palancas';

  @override
  String get settingsDisplayHarpPedal => 'Pedales';

  @override
  String get settingsFeedbackRow => 'Enviar comentarios';

  @override
  String get settingsFeedbackRowHint => 'Ayúdanos a mejorar Harpie';

  @override
  String get settingsShareUsageStats => 'Compartir estadísticas anónimas';

  @override
  String get settingsShareUsageStatsHint =>
      'Sin cuenta ni anuncios. Nos ayuda a mejorar Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Ayúdanos a mejorar Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Las estadísticas de uso nos muestran qué funciones usas y dónde se complica la afinación, para mejorar Harpie para todos los músicos. Nunca tu audio, sin cuenta ni ID de publicidad. Puedes desactivarlas cuando quieras en Ajustes.';

  @override
  String get usageStatsNoticeKeepBtn => 'Acepto';

  @override
  String get usageStatsNoticeSettingsBtn => 'Ir a Ajustes';

  @override
  String get feedbackTitle => 'Enviar comentarios';

  @override
  String get feedbackHint => '¿Qué funciona? ¿Qué no?';

  @override
  String get feedbackSendBtn => 'Enviar';

  @override
  String get feedbackCancelBtn => 'Cancelar';

  @override
  String get feedbackThanks => 'Gracias — leemos cada mensaje.';

  @override
  String get feedbackError => 'No se pudo enviar. Inténtalo de nuevo.';

  @override
  String get feedbackTroubleTitle => '¿Problemas para afinar?';

  @override
  String get feedbackTroubleBtn => 'Cuéntanos';

  @override
  String get feedbackRatingQuestion => '¿Qué tal te funciona Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Me encanta';

  @override
  String get feedbackRatingFine => 'Está bien';

  @override
  String get feedbackRatingNeedsWork => 'Hay que mejorarlo';

  @override
  String get feedbackRatingFrustrating => 'Frustrante';

  @override
  String get settingsLayoutLabel => 'Diseño';

  @override
  String get layoutNameClassic => 'Clásico';

  @override
  String get layoutNameDevice => 'Afinador';

  @override
  String get layoutOfferTitle => 'Descubre el nuevo diseño';

  @override
  String get layoutOfferMsg =>
      'Aguja, luces de afinación y una gran tecla de inicio: como un afinador de verdad. Toca una cuerda para oírla.';

  @override
  String get layoutOfferTryBtn => 'Probar';

  @override
  String get layoutOfferNotNowBtn => 'Quizás luego';

  @override
  String get layoutLaterSnack =>
      'El nuevo diseño te espera en Ajustes cuando quieras.';

  @override
  String get layoutSwitchedSnack =>
      'Nuevo diseño activado. Puedes volver al anterior cuando quieras en Ajustes.';

  @override
  String get layoutSwitchBackBtn => 'Volver';

  @override
  String get deviceIdleMsg => 'Pulsa la tecla del micrófono para empezar';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'CENT';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'tocar esta cuerda';

  @override
  String get instrumentQuestionMsg =>
      'Harpie te mostrará las cuerdas que debes afinar.';

  @override
  String get instrumentQuestionOther => 'Otro instrumento';

  @override
  String get leverSetupTitle => 'Configura tu arpa de palancas';

  @override
  String get leverSetupMsg =>
      'Ajusta el número de cuerdas y el registro de tu arpa.';

  @override
  String get leverSetupDoneBtn => 'Listo';

  @override
  String leverSetupDefaultBtn(int count) {
    return 'Usar predeterminado ($count cuerdas)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return 'Cámbialo cuando quieras con la tecla $key o en Ajustes.';
  }
}
