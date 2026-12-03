// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get tunerTitle => '调音器';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsInstrumentLabel => '乐器';

  @override
  String get settingsInstrumentNone => '无';

  @override
  String get settingsNoteDisplayLabel => '音符';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  一律显示降号';

  @override
  String get settingsAlwaysShowFlatsHint => '例：B♭ 而非 A♯';

  @override
  String get settingsShowScientificOctaveToggle => '显示科学音高八度';

  @override
  String get settingsShowScientificOctaveHint => '例：A♭4 而非 A♭';

  @override
  String get settingsOctaveNumberLabel => '八度音';

  @override
  String get settingsA4CalibLabel => 'A4 基准音';

  @override
  String get settingsA4CalibStandard => '重置为 440 Hz';

  @override
  String get harpTypeLapHarp => '膝琴';

  @override
  String get harpTypeLapHarpSubtitle => '15 弦 · C4–C6';

  @override
  String get harpTypeLeverHarp => '拨键竖琴';

  @override
  String get harpTypeLeverHarpSubtitle => '34 弦 · A♭1–F6 · 降E大调';

  @override
  String get harpTypePedalHarp => '踏板竖琴';

  @override
  String get harpTypePedalHarpSubtitle => '47 弦 · 7C♭–0G♭ · 降音位';

  @override
  String get settingsDarkModeToggle => '深色模式';

  @override
  String get settingsThemeLabel => '主题';

  @override
  String get settingsLanguageLabel => '语言';

  @override
  String get selectYourInstrument => '选择乐器';

  @override
  String get tunerStartBtn => '开始调音';

  @override
  String get tunerStopBtn => '停止';

  @override
  String get gaugeListeningMsg => '正在聆听音符…';

  @override
  String get gaugeTapToBeginMsg => '点击以开始调音';

  @override
  String get gaugeStaleSemantics => '读数已超时 — 请演奏音符';

  @override
  String get modeAuto => '自动';

  @override
  String get modeReference => '参照';

  @override
  String get referenceTapHint => '点击琴弦以聆听并调音';

  @override
  String get pitchLightFlatLabel => '偏低';

  @override
  String get pitchLightInTuneLabel => '准确';

  @override
  String get pitchLightSharpLabel => '偏高';

  @override
  String get errorMicDeniedTitle => '麦克风访问权限已关闭。';

  @override
  String get errorMicDeniedMsg => '点「打开设置」，开启「麦克风」，再回来点「开始调音」。';

  @override
  String get errorMicDeniedBtn => '打开设置';

  @override
  String get errorMicBusyTitle => '其他 App 或通话正在使用麦克风。';

  @override
  String get errorMicBusyMsg => '请结束通话或关闭该 App，再点「重试」。';

  @override
  String get errorMicStartFailedTitle => '无法启动麦克风。';

  @override
  String get errorMicStartFailedMsg =>
      '请关闭其他使用麦克风的 App，再点「重试」。若问题持续发生，请重新启动 Harpie。';

  @override
  String get errorMicRetryBtn => '重试';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count 弦 · $bottomNote–$topNote · 降E大调';
  }

  @override
  String get settingsLeverStringCountLabel => '弦数';

  @override
  String get settingsLeverLowestLabel => '最低音弦';

  @override
  String get settingsLeverHighestLabel => '最高音弦';

  @override
  String get settingsLeverRangeLabel => '音域';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count 弦';
  }

  @override
  String get settingsShowReminderToggle => '调音提醒';

  @override
  String get settingsShowReminderToggleHint => '提醒把所有踏板/拨键调至 ♭ 位';

  @override
  String get reminderPedalSnack => '调音前把踏板放至 ♭ 位。';

  @override
  String get reminderLeverSnack => '调音前把所有拨键放下。';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack => '音量已关闭。调高音量即可听到琴弦的声音。';

  @override
  String get settingsDisplayLabelInstrument => '竖琴';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => '弦数';

  @override
  String get settingsDisplayHarpLever => '拨键';

  @override
  String get settingsDisplayHarpPedal => '踏板';

  @override
  String get settingsFeedbackRow => '发送反馈';

  @override
  String get settingsFeedbackRowHint => '帮助我们改进 Harpie';

  @override
  String get settingsShareUsageStats => '分享匿名使用统计';

  @override
  String get settingsShareUsageStatsHint => '无需账号，无广告。帮助我们改进 Harpie。';

  @override
  String get usageStatsNoticeTitle => '一起让 Harpie 更好';

  @override
  String get usageStatsNoticeMsg =>
      '分享使用统计能让我们知道大家常用哪些功能、调音时在哪里卡住，帮我们为每位音乐人把 Harpie 做得更好。绝不包含你的声音，无需账号，不含广告标识符。随时可在「设置」中关闭。';

  @override
  String get usageStatsNoticeKeepBtn => '同意';

  @override
  String get usageStatsNoticeSettingsBtn => '前往设置';

  @override
  String get feedbackTitle => '发送反馈';

  @override
  String get feedbackHint => '哪些好用？哪些不好用？';

  @override
  String get feedbackSendBtn => '发送';

  @override
  String get feedbackCancelBtn => '取消';

  @override
  String get feedbackThanks => '谢谢——我们会阅读每一条留言。';

  @override
  String get feedbackError => '发送失败，请重试。';

  @override
  String get feedbackTroubleTitle => '调音遇到问题了吗？';

  @override
  String get feedbackTroubleBtn => '告诉我们';

  @override
  String get feedbackRatingQuestion => 'Harpie 用起来怎么样？';

  @override
  String get feedbackRatingLoveIt => '很棒';

  @override
  String get feedbackRatingFine => '还不错';

  @override
  String get feedbackRatingNeedsWork => '有待改进';

  @override
  String get feedbackRatingFrustrating => '很糟糕';

  @override
  String get settingsDeviceLayoutToggle => '设备布局';

  @override
  String get settingsDeviceLayoutHint => '外观像手持调音器';

  @override
  String get layoutOfferTitle => '试试新布局？';

  @override
  String get layoutOfferMsg =>
      'Harpie 现在可以像手持调音器一样，有指针屏幕、调音指示灯和两个大按键。你的主题和设置保持不变。';

  @override
  String get layoutOfferTryBtn => '试试看';

  @override
  String get layoutOfferNotNowBtn => '以后再说';

  @override
  String get layoutLaterTitle => '随时都能试';

  @override
  String layoutLaterMsg(String section, String setting) {
    return '你可以随时在「设置 › $section › $setting」切换到新布局。';
  }

  @override
  String get layoutLaterOkBtn => '知道了';

  @override
  String get deviceIdleMsg => '按麦克风键开始';

  @override
  String get deviceAnnAuto => '自动';

  @override
  String get deviceAnnRef => '参照';

  @override
  String deviceAnnLever(int count) {
    return '拨键 $count';
  }

  @override
  String get deviceAnnPedal => '踏板';

  @override
  String get deviceAnnChromatic => '半音阶';

  @override
  String deviceAnnA4(int hz) {
    return 'A4 $hz';
  }

  @override
  String deviceHz(String hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => '音分';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get deviceReferenceKey => '参照音';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get tunerTitle => '調音器';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsInstrumentLabel => '樂器';

  @override
  String get settingsInstrumentNone => '無';

  @override
  String get settingsNoteDisplayLabel => '音符';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  一律顯示降號';

  @override
  String get settingsAlwaysShowFlatsHint => '例：B♭ 而非 A♯';

  @override
  String get settingsShowScientificOctaveToggle => '顯示科學音高八度';

  @override
  String get settingsShowScientificOctaveHint => '例：A♭4 而非 A♭';

  @override
  String get settingsOctaveNumberLabel => '八度音';

  @override
  String get settingsA4CalibLabel => 'A4 基準音';

  @override
  String get settingsA4CalibStandard => '重置為 440 Hz';

  @override
  String get harpTypeLapHarp => '膝琴';

  @override
  String get harpTypeLapHarpSubtitle => '15 弦 · C4–C6';

  @override
  String get harpTypeLeverHarp => '撥鍵豎琴';

  @override
  String get harpTypeLeverHarpSubtitle => '34 弦 · A♭1–F6 · 降E大調';

  @override
  String get harpTypePedalHarp => '踏板豎琴';

  @override
  String get harpTypePedalHarpSubtitle => '47 弦 · 7C♭–0G♭ · 降音位';

  @override
  String get settingsDarkModeToggle => '深色模式';

  @override
  String get settingsThemeLabel => '主題';

  @override
  String get settingsLanguageLabel => '語言';

  @override
  String get selectYourInstrument => '選擇樂器';

  @override
  String get tunerStartBtn => '開始調音';

  @override
  String get tunerStopBtn => '停止';

  @override
  String get gaugeListeningMsg => '正在聆聽音符…';

  @override
  String get gaugeTapToBeginMsg => '點擊以開始調音';

  @override
  String get gaugeStaleSemantics => '讀數已逾時 — 請演奏音符';

  @override
  String get modeAuto => '自動';

  @override
  String get modeReference => '參照';

  @override
  String get referenceTapHint => '點擊琴弦以聆聽並調音';

  @override
  String get pitchLightFlatLabel => '偏低';

  @override
  String get pitchLightInTuneLabel => '準確';

  @override
  String get pitchLightSharpLabel => '偏高';

  @override
  String get errorMicDeniedTitle => '麥克風存取已關閉。';

  @override
  String get errorMicDeniedMsg => '點「開啟設定」，開啟「麥克風」，再回來點「開始調音」。';

  @override
  String get errorMicDeniedBtn => '開啟設定';

  @override
  String get errorMicBusyTitle => '其他 App 或通話正在使用麥克風。';

  @override
  String get errorMicBusyMsg => '請結束通話或關閉該 App，再點「重試」。';

  @override
  String get errorMicStartFailedTitle => '無法啟動麥克風。';

  @override
  String get errorMicStartFailedMsg =>
      '請關閉其他使用麥克風的 App，再點「重試」。若問題持續發生，請重新啟動 Harpie。';

  @override
  String get errorMicRetryBtn => '重試';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count 弦 · $bottomNote–$topNote · 降E大調';
  }

  @override
  String get settingsLeverStringCountLabel => '弦數';

  @override
  String get settingsLeverLowestLabel => '最低音弦';

  @override
  String get settingsLeverHighestLabel => '最高音弦';

  @override
  String get settingsLeverRangeLabel => '音域';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count 弦';
  }

  @override
  String get settingsShowReminderToggle => '調音提醒';

  @override
  String get settingsShowReminderToggleHint => '提醒把所有踏板/撥鍵調至 ♭ 位';

  @override
  String get reminderPedalSnack => '調音前把踏板放至 ♭ 位。';

  @override
  String get reminderLeverSnack => '調音前把所有撥鍵放下。';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack => '音量已關閉。調高音量就能聽到琴弦的聲音。';

  @override
  String get settingsDisplayLabelInstrument => '豎琴';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => '弦數';

  @override
  String get settingsDisplayHarpLever => '撥鍵';

  @override
  String get settingsDisplayHarpPedal => '踏板';

  @override
  String get settingsFeedbackRow => '傳送意見';

  @override
  String get settingsFeedbackRowHint => '協助我們改進 Harpie';

  @override
  String get settingsShareUsageStats => '分享匿名使用統計';

  @override
  String get settingsShareUsageStatsHint => '無需帳號，無廣告。協助我們改進 Harpie。';

  @override
  String get usageStatsNoticeTitle => '一起讓 Harpie 更好';

  @override
  String get usageStatsNoticeMsg =>
      '分享使用統計能讓我們知道大家常用哪些功能、調音時在哪裡卡住，幫我們為每位音樂人把 Harpie 做得更好。絕不包含你的聲音，無需帳號，不含廣告識別碼。隨時可在「設定」中關閉。';

  @override
  String get usageStatsNoticeKeepBtn => '同意';

  @override
  String get usageStatsNoticeSettingsBtn => '前往設定';

  @override
  String get feedbackTitle => '傳送意見';

  @override
  String get feedbackHint => '哪些好用？哪些不好用？';

  @override
  String get feedbackSendBtn => '傳送';

  @override
  String get feedbackCancelBtn => '取消';

  @override
  String get feedbackThanks => '謝謝——我們會閱讀每一則訊息。';

  @override
  String get feedbackError => '傳送失敗，請重試。';

  @override
  String get feedbackTroubleTitle => '調音遇到問題嗎？';

  @override
  String get feedbackTroubleBtn => '告訴我們';

  @override
  String get feedbackRatingQuestion => 'Harpie 用起來如何？';

  @override
  String get feedbackRatingLoveIt => '很棒';

  @override
  String get feedbackRatingFine => '還不錯';

  @override
  String get feedbackRatingNeedsWork => '有待改進';

  @override
  String get feedbackRatingFrustrating => '很糟糕';

  @override
  String get settingsDeviceLayoutToggle => '裝置版面';

  @override
  String get settingsDeviceLayoutHint => '外觀像手持調音器';

  @override
  String get layoutOfferTitle => '試試新版面？';

  @override
  String get layoutOfferMsg =>
      'Harpie 現在可以像手持調音器一樣，有指針螢幕、調音指示燈和兩個大按鍵。你的主題和設定維持不變。';

  @override
  String get layoutOfferTryBtn => '試試看';

  @override
  String get layoutOfferNotNowBtn => '以後再說';

  @override
  String get layoutLaterTitle => '隨時都能試';

  @override
  String layoutLaterMsg(String section, String setting) {
    return '你可以隨時在「設定 › $section › $setting」切換到新版面。';
  }

  @override
  String get layoutLaterOkBtn => '知道了';

  @override
  String get deviceIdleMsg => '按麥克風鍵開始';

  @override
  String get deviceAnnAuto => '自動';

  @override
  String get deviceAnnRef => '參照';

  @override
  String deviceAnnLever(int count) {
    return '撥鍵 $count';
  }

  @override
  String get deviceAnnPedal => '踏板';

  @override
  String get deviceAnnChromatic => '半音階';

  @override
  String deviceAnnA4(int hz) {
    return 'A4 $hz';
  }

  @override
  String deviceHz(String hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => '音分';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get deviceReferenceKey => '參照音';
}
