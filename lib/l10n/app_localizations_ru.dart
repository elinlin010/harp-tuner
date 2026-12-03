// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get tunerTitle => 'ТЮНЕР';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsInstrumentLabel => 'Инструмент';

  @override
  String get settingsInstrumentNone => 'Нет';

  @override
  String get settingsNoteDisplayLabel => 'Нота';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  Всегда бемоли';

  @override
  String get settingsAlwaysShowFlatsHint => 'напр. B♭ вместо A♯';

  @override
  String get settingsShowScientificOctaveToggle => 'Научная нотация октав';

  @override
  String get settingsShowScientificOctaveHint => 'напр. A♭4 вместо A♭';

  @override
  String get settingsOctaveNumberLabel => 'Номер октавы';

  @override
  String get settingsA4CalibLabel => 'Эталон A4';

  @override
  String get settingsA4CalibStandard => 'Сбросить на 440 Гц';

  @override
  String get harpTypeLapHarp => 'Малая арфа';

  @override
  String get harpTypeLapHarpSubtitle => '15 струн · C4–C6';

  @override
  String get harpTypeLeverHarp => 'Рычажная арфа';

  @override
  String get harpTypeLeverHarpSubtitle => '34 струны · A♭1–F6 · Ми♭ мажор';

  @override
  String get harpTypePedalHarp => 'Педальная арфа';

  @override
  String get harpTypePedalHarpSubtitle => '47 струн · 7C♭–0G♭ · бемоли';

  @override
  String get settingsDarkModeToggle => 'Тёмная тема';

  @override
  String get settingsThemeLabel => 'Тема';

  @override
  String get settingsLanguageLabel => 'Язык';

  @override
  String get selectYourInstrument => 'Выберите инструмент';

  @override
  String get tunerStartBtn => 'Настроить';

  @override
  String get tunerStopBtn => 'Стоп';

  @override
  String get gaugeListeningMsg => 'Слушаю ноту…';

  @override
  String get gaugeTapToBeginMsg => 'Нажмите «Настроить», чтобы начать';

  @override
  String get gaugeStaleSemantics => 'Показания устарели — сыграйте ноту';

  @override
  String get modeAuto => 'Авто';

  @override
  String get modeReference => 'Эталон';

  @override
  String get referenceTapHint =>
      'Нажмите на струну, чтобы услышать её и настроить';

  @override
  String get pitchLightFlatLabel => 'Ниже';

  @override
  String get pitchLightInTuneLabel => 'Чисто';

  @override
  String get pitchLightSharpLabel => 'Выше';

  @override
  String get errorMicDeniedTitle => 'Доступ к микрофону выключен.';

  @override
  String get errorMicDeniedMsg =>
      'Нажмите «Открыть настройки», включите микрофон, вернитесь и нажмите «Настроить».';

  @override
  String get errorMicDeniedBtn => 'Открыть настройки';

  @override
  String get errorMicBusyTitle =>
      'Микрофон занят другим приложением или звонком.';

  @override
  String get errorMicBusyMsg =>
      'Завершите звонок или закройте приложение, затем нажмите «Повторить».';

  @override
  String get errorMicStartFailedTitle => 'Не удалось включить микрофон.';

  @override
  String get errorMicStartFailedMsg =>
      'Закройте другие приложения, использующие микрофон, и нажмите «Повторить». Если не поможет, перезапустите Harpie.';

  @override
  String get errorMicRetryBtn => 'Повторить';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return 'Струн: $count · $bottomNote–$topNote · Ми♭ мажор';
  }

  @override
  String get settingsLeverStringCountLabel => 'Число струн';

  @override
  String get settingsLeverLowestLabel => 'Нижняя струна';

  @override
  String get settingsLeverHighestLabel => 'Верхняя струна';

  @override
  String get settingsLeverRangeLabel => 'Диапазон';

  @override
  String settingsLeverStringCountValue(int count) {
    return 'Струн: $count';
  }

  @override
  String get settingsShowReminderToggle => 'Напоминание о настройке';

  @override
  String get settingsShowReminderToggleHint =>
      'Напомнить перевести педали/рычаги в бемоль';

  @override
  String get reminderPedalSnack =>
      'Перед настройкой переведите все педали в бемоль';

  @override
  String get reminderLeverSnack => 'Перед настройкой опустите все рычаги';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack =>
      'Звук выключен. Увеличьте громкость, чтобы услышать струну.';

  @override
  String get settingsDisplayLabelInstrument => 'АРФА';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => 'СТРУНЫ';

  @override
  String get settingsDisplayHarpLever => 'Рычажная';

  @override
  String get settingsDisplayHarpPedal => 'Педальная';

  @override
  String get settingsFeedbackRow => 'Отправить отзыв';

  @override
  String get settingsFeedbackRowHint => 'Помогите нам улучшить Harpie';

  @override
  String get settingsShareUsageStats => 'Отправлять анонимную статистику';

  @override
  String get settingsShareUsageStatsHint =>
      'Без аккаунта и рекламы. Помогает улучшать Harpie.';

  @override
  String get usageStatsNoticeTitle => 'Помогите нам улучшить Harpie';

  @override
  String get usageStatsNoticeMsg =>
      'Статистика использования показывает, какими функциями вы пользуетесь и где настройка даётся труднее, — так мы делаем Harpie лучше для всех музыкантов. Никогда не ваш звук, без аккаунта и рекламного ID. Отключить её можно в любой момент в настройках.';

  @override
  String get usageStatsNoticeKeepBtn => 'Принимаю';

  @override
  String get usageStatsNoticeSettingsBtn => 'В настройки';

  @override
  String get feedbackTitle => 'Отправить отзыв';

  @override
  String get feedbackHint => 'Что работает? Что нет?';

  @override
  String get feedbackSendBtn => 'Отправить';

  @override
  String get feedbackCancelBtn => 'Отмена';

  @override
  String get feedbackThanks => 'Спасибо — мы читаем каждое сообщение.';

  @override
  String get feedbackError => 'Не удалось отправить. Попробуйте ещё раз.';

  @override
  String get feedbackTroubleTitle => 'Трудности с настройкой?';

  @override
  String get feedbackTroubleBtn => 'Расскажите';

  @override
  String get feedbackRatingQuestion => 'Как вам Harpie?';

  @override
  String get feedbackRatingLoveIt => 'Отлично';

  @override
  String get feedbackRatingFine => 'Нормально';

  @override
  String get feedbackRatingNeedsWork => 'Надо доработать';

  @override
  String get feedbackRatingFrustrating => 'Раздражает';

  @override
  String get settingsDeviceLayoutToggle => 'Вид устройства';

  @override
  String get settingsDeviceLayoutHint => 'Как ручной тюнер';

  @override
  String get layoutOfferTitle => 'Попробовать новый вид?';

  @override
  String get layoutOfferMsg =>
      'Теперь Harpie может выглядеть как ручной тюнер: стрелочный экран, индикаторы настройки и две большие клавиши. Тема и настройки останутся прежними.';

  @override
  String get layoutOfferTryBtn => 'Попробовать';

  @override
  String get layoutOfferNotNowBtn => 'Не сейчас';

  @override
  String get layoutLaterTitle => 'Можно в любой момент';

  @override
  String layoutLaterMsg(String section, String setting) {
    return 'Перейти на новый вид можно в любой момент: Настройки › $section › $setting.';
  }

  @override
  String get layoutLaterOkBtn => 'Понятно';

  @override
  String get deviceIdleMsg => 'Нажмите клавишу микрофона, чтобы начать';

  @override
  String get deviceAnnAuto => 'АВТО';

  @override
  String get deviceAnnRef => 'ЭТАЛОН';

  @override
  String deviceAnnLever(int count) {
    return 'РЫЧАЖН. $count';
  }

  @override
  String get deviceAnnPedal => 'ПЕДАЛЬН.';

  @override
  String get deviceAnnChromatic => 'ХРОМАТИКА';

  @override
  String deviceAnnA4(int hz) {
    return 'A4 $hz';
  }

  @override
  String deviceHz(String hz) {
    return '$hz Гц';
  }

  @override
  String get deviceScaleUnit => 'ЦЕНТ';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get deviceReferenceKey => 'Эталонные тоны';
}
