// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get tunerTitle => '튜너';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsInstrumentLabel => '악기';

  @override
  String get settingsInstrumentNone => '없음';

  @override
  String get settingsNoteDisplayLabel => '음이름';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  항상 플랫으로 표시';

  @override
  String get settingsAlwaysShowFlatsHint => '예: A♯ 대신 B♭';

  @override
  String get settingsShowScientificOctaveToggle => '옥타브 번호 표시';

  @override
  String get settingsShowScientificOctaveHint => '예: A♭ 대신 A♭4';

  @override
  String get settingsOctaveNumberLabel => '옥타브 번호';

  @override
  String get settingsA4CalibLabel => '기준음 A4';

  @override
  String get settingsA4CalibStandard => '440 Hz로 재설정';

  @override
  String get harpTypeLapHarp => '랩 하프';

  @override
  String get harpTypeLapHarpSubtitle => '15현 · C4–C6';

  @override
  String get harpTypeLeverHarp => '레버 하프';

  @override
  String get harpTypeLeverHarpSubtitle => '34현 · A♭1–F6 · E♭ 장조';

  @override
  String get harpTypePedalHarp => '페달 하프';

  @override
  String get harpTypePedalHarpSubtitle => '47현 · 7C♭–0G♭ · 플랫 위치';

  @override
  String get settingsDarkModeToggle => '다크 모드';

  @override
  String get settingsThemeLabel => '테마';

  @override
  String get settingsLanguageLabel => '언어';

  @override
  String get selectYourInstrument => '악기를 선택하세요';

  @override
  String get tunerStartBtn => '튜닝 시작';

  @override
  String get tunerStopBtn => '정지';

  @override
  String get gaugeListeningMsg => '소리를 듣는 중…';

  @override
  String get gaugeTapToBeginMsg => '\'튜닝 시작\'을 탭하여 시작하세요';

  @override
  String get gaugeStaleSemantics => '측정값이 오래되었습니다 — 음을 연주하세요';

  @override
  String get modeAuto => '자동';

  @override
  String get modeReference => '기준음';

  @override
  String get pitchLightFlatLabel => '낮음';

  @override
  String get pitchLightInTuneLabel => '정확함';

  @override
  String get pitchLightSharpLabel => '높음';

  @override
  String get errorMicDeniedTitle => '마이크 접근이 꺼져 있습니다.';

  @override
  String get errorMicDeniedMsg =>
      '\'설정 열기\'를 탭해 마이크를 켠 다음, 돌아와서 \'튜닝 시작\'을 탭하세요.';

  @override
  String get errorMicDeniedBtn => '설정 열기';

  @override
  String get errorMicBusyTitle => '다른 앱이나 통화가 마이크를 사용 중입니다.';

  @override
  String get errorMicBusyMsg => '통화를 끝내거나 앱을 닫은 다음 \'다시 시도\'를 탭하세요.';

  @override
  String get errorMicStartFailedTitle => '마이크를 시작할 수 없습니다.';

  @override
  String get errorMicStartFailedMsg =>
      '마이크를 사용하는 다른 앱을 닫고 \'다시 시도\'를 탭하세요. 계속되면 Harpie를 다시 시작하세요.';

  @override
  String get errorMicRetryBtn => '다시 시도';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count현 · $bottomNote–$topNote · E♭ 장조';
  }

  @override
  String get settingsLeverStringCountLabel => '현의 수';

  @override
  String get settingsLeverLowestLabel => '가장 낮은 현';

  @override
  String get settingsLeverHighestLabel => '가장 높은 현';

  @override
  String get settingsLeverRangeLabel => '음역';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count현';
  }

  @override
  String get settingsShowReminderToggle => '튜닝 알림';

  @override
  String get settingsShowReminderToggleHint => '모든 페달/레버를 플랫으로 두라고 알려 줍니다';

  @override
  String get reminderPedalSnack => '튜닝 전에 모든 페달을 플랫으로 두세요';

  @override
  String get reminderLeverSnack => '튜닝 전에 모든 레버를 내리세요';

  @override
  String get reminderDismissBtn => '확인';

  @override
  String get volumeOffSnack => '음량이 꺼져 있습니다. 현 소리를 들으려면 음량을 높이세요.';

  @override
  String get settingsDisplayLabelInstrument => '하프';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => '현';

  @override
  String get settingsDisplayHarpLever => '레버';

  @override
  String get settingsDisplayHarpPedal => '페달';

  @override
  String get settingsFeedbackRow => '의견 보내기';

  @override
  String get settingsFeedbackRowHint => 'Harpie 개선에 도움을 주세요';

  @override
  String get settingsShareUsageStats => '익명 사용 통계 공유';

  @override
  String get settingsShareUsageStatsHint => '계정도 광고도 없습니다. Harpie 개선에 도움이 됩니다.';

  @override
  String get usageStatsNoticeTitle => 'Harpie 개선에 도움을 주세요';

  @override
  String get usageStatsNoticeMsg =>
      '사용 통계를 공유하면 어떤 기능을 쓰는지, 튜닝이 어디서 어려운지 알 수 있어 모든 연주자를 위해 Harpie를 개선할 수 있습니다. 소리는 절대 보내지 않으며 계정이나 광고 ID도 없습니다. 설정에서 언제든지 끌 수 있습니다.';

  @override
  String get usageStatsNoticeKeepBtn => '동의합니다';

  @override
  String get usageStatsNoticeSettingsBtn => '설정으로 이동';

  @override
  String get feedbackTitle => '의견 보내기';

  @override
  String get feedbackHint => '무엇이 좋고, 무엇이 불편한가요?';

  @override
  String get feedbackSendBtn => '보내기';

  @override
  String get feedbackCancelBtn => '취소';

  @override
  String get feedbackThanks => '감사합니다. 모든 메시지를 읽고 있습니다.';

  @override
  String get feedbackError => '보내지 못했습니다. 다시 시도해 주세요.';

  @override
  String get feedbackTroubleTitle => '튜닝에 어려움이 있나요?';

  @override
  String get feedbackTroubleBtn => '알려 주세요';

  @override
  String get feedbackRatingQuestion => 'Harpie는 어떠신가요?';

  @override
  String get feedbackRatingLoveIt => '아주 좋아요';

  @override
  String get feedbackRatingFine => '괜찮아요';

  @override
  String get feedbackRatingNeedsWork => '개선이 필요해요';

  @override
  String get feedbackRatingFrustrating => '불편해요';

  @override
  String get settingsLayoutLabel => '레이아웃';

  @override
  String get layoutNameClassic => '클래식';

  @override
  String get layoutNameDevice => '튜너';

  @override
  String get layoutOfferTitle => '새 레이아웃을 만나 보세요';

  @override
  String get layoutOfferMsg =>
      '바늘, 튜닝 표시등, 큰 시작 키까지. 진짜 튜너처럼 쓸 수 있습니다. 현을 탭하면 소리를 들을 수 있습니다.';

  @override
  String get layoutOfferTryBtn => '사용해 보기';

  @override
  String get layoutOfferNotNowBtn => '나중에';

  @override
  String get layoutLaterSnack => '새 레이아웃은 설정에서 언제든지 고를 수 있습니다.';

  @override
  String get layoutSwitchedSnack => '새 레이아웃으로 바꿨습니다. 설정에서 언제든지 되돌릴 수 있습니다.';

  @override
  String get layoutSwitchBackBtn => '되돌리기';

  @override
  String get deviceIdleMsg => '마이크 키를 눌러 시작하세요';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => '센트';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => '이 현 연주하기';

  @override
  String get instrumentQuestionMsg => '선택한 악기에 맞는 현을 보여 줍니다.';

  @override
  String get instrumentQuestionOther => '다른 악기';

  @override
  String get leverSetupTitle => '레버 하프 설정';

  @override
  String get leverSetupMsg => '사용 중인 하프에 맞게 현의 수와 음역을 조정하세요.';

  @override
  String get leverSetupDoneBtn => '완료';

  @override
  String leverSetupDefaultBtn(int count) {
    return '기본값 사용 ($count현)';
  }

  @override
  String instrumentChangeSnack(String key) {
    return '‘$key’ 키나 설정에서 언제든지 바꿀 수 있습니다.';
  }
}
