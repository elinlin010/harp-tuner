// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get tunerTitle => 'チューナー';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsInstrumentLabel => '楽器';

  @override
  String get settingsInstrumentNone => 'なし';

  @override
  String get settingsNoteDisplayLabel => '音名';

  @override
  String get settingsAlwaysShowFlatsToggle => '♭  常にフラットで表示';

  @override
  String get settingsAlwaysShowFlatsHint => '例：A♯ではなくB♭';

  @override
  String get settingsShowScientificOctaveToggle => 'オクターブ番号を表示';

  @override
  String get settingsShowScientificOctaveHint => '例：A♭ではなくA♭4';

  @override
  String get settingsOctaveNumberLabel => 'オクターブ番号';

  @override
  String get settingsA4CalibLabel => '基準音 A4';

  @override
  String get settingsA4CalibStandard => '440 Hzに戻す';

  @override
  String get harpTypeLapHarp => 'ラップハープ';

  @override
  String get harpTypeLapHarpSubtitle => '15弦 · C4–C6';

  @override
  String get harpTypeLeverHarp => 'レバーハープ';

  @override
  String get harpTypeLeverHarpSubtitle => '34弦 · A♭1–F6 · E♭メジャー';

  @override
  String get harpTypePedalHarp => 'ペダルハープ';

  @override
  String get harpTypePedalHarpSubtitle => '47弦 · 7C♭–0G♭ · フラット位置';

  @override
  String get settingsDarkModeToggle => 'ダークモード';

  @override
  String get settingsThemeLabel => 'テーマ';

  @override
  String get settingsLanguageLabel => '言語';

  @override
  String get selectYourInstrument => '楽器を選んでください';

  @override
  String get tunerStartBtn => 'チューニング開始';

  @override
  String get tunerStopBtn => '停止';

  @override
  String get gaugeListeningMsg => '音を聴いています…';

  @override
  String get gaugeTapToBeginMsg => '「チューニング開始」をタップしてください';

  @override
  String get gaugeStaleSemantics => '表示が古くなっています — 音を鳴らしてください';

  @override
  String get modeAuto => '自動';

  @override
  String get modeReference => '基準音';

  @override
  String get pitchLightFlatLabel => '低い';

  @override
  String get pitchLightInTuneLabel => '合っています';

  @override
  String get pitchLightSharpLabel => '高い';

  @override
  String get errorMicDeniedTitle => 'マイクへのアクセスがオフです。';

  @override
  String get errorMicDeniedMsg =>
      '「設定を開く」をタップしてマイクをオンにし、戻って「チューニング開始」をタップしてください。';

  @override
  String get errorMicDeniedBtn => '設定を開く';

  @override
  String get errorMicBusyTitle => '別のアプリか通話がマイクを使用中です。';

  @override
  String get errorMicBusyMsg => '通話を終えるかアプリを閉じてから、「再試行」をタップしてください。';

  @override
  String get errorMicStartFailedTitle => 'マイクを開始できませんでした。';

  @override
  String get errorMicStartFailedMsg =>
      'マイクを使う他のアプリを閉じて「再試行」をタップしてください。続く場合はHarpieを再起動してください。';

  @override
  String get errorMicRetryBtn => '再試行';

  @override
  String harpTypeLeverHarpSubtitleFmt(
    int count,
    String bottomNote,
    String topNote,
  ) {
    return '$count弦 · $bottomNote–$topNote · E♭メジャー';
  }

  @override
  String get settingsLeverStringCountLabel => '弦の数';

  @override
  String get settingsLeverLowestLabel => '最低弦';

  @override
  String get settingsLeverHighestLabel => '最高弦';

  @override
  String get settingsLeverRangeLabel => '音域';

  @override
  String settingsLeverStringCountValue(int count) {
    return '$count弦';
  }

  @override
  String get settingsShowReminderToggle => 'チューニングのリマインダー';

  @override
  String get settingsShowReminderToggleHint => 'ペダル／レバーをすべてフラットにするよう知らせます';

  @override
  String get reminderPedalSnack => 'チューニング前にペダルをすべてフラットにしてください';

  @override
  String get reminderLeverSnack => 'チューニング前にレバーをすべて下ろしてください';

  @override
  String get reminderDismissBtn => 'OK';

  @override
  String get volumeOffSnack => '音量がオフです。弦の音を聴くには音量を上げてください。';

  @override
  String get settingsDisplayLabelInstrument => 'ハープ';

  @override
  String get settingsDisplayLabelA4 => 'A4';

  @override
  String get settingsDisplayLabelStrings => '弦';

  @override
  String get settingsDisplayHarpLever => 'レバー';

  @override
  String get settingsDisplayHarpPedal => 'ペダル';

  @override
  String get settingsFeedbackRow => 'フィードバックを送る';

  @override
  String get settingsFeedbackRowHint => 'Harpieの改善にご協力ください';

  @override
  String get settingsShareUsageStats => '匿名の利用統計を共有';

  @override
  String get settingsShareUsageStatsHint => 'アカウント不要、広告なし。Harpieの改善に役立ちます。';

  @override
  String get usageStatsNoticeTitle => 'Harpieの改善にご協力ください';

  @override
  String get usageStatsNoticeMsg =>
      '利用統計を共有すると、よく使われる機能やチューニングでつまずく場面がわかり、すべての演奏者のためにHarpieを改善できます。音声は一切送信せず、アカウントも広告IDも使いません。設定からいつでもオフにできます。';

  @override
  String get usageStatsNoticeKeepBtn => '同意する';

  @override
  String get usageStatsNoticeSettingsBtn => '設定へ移動';

  @override
  String get feedbackTitle => 'フィードバックを送る';

  @override
  String get feedbackHint => '良い点は？うまくいかない点は？';

  @override
  String get feedbackSendBtn => '送信';

  @override
  String get feedbackCancelBtn => 'キャンセル';

  @override
  String get feedbackThanks => 'ありがとうございます。すべてのメッセージに目を通しています。';

  @override
  String get feedbackError => '送信できませんでした。もう一度お試しください。';

  @override
  String get feedbackTroubleTitle => 'チューニングでお困りですか？';

  @override
  String get feedbackTroubleBtn => 'お知らせください';

  @override
  String get feedbackRatingQuestion => 'Harpieの使い心地はいかがですか？';

  @override
  String get feedbackRatingLoveIt => 'とても良い';

  @override
  String get feedbackRatingFine => 'まあまあ';

  @override
  String get feedbackRatingNeedsWork => '改善が必要';

  @override
  String get feedbackRatingFrustrating => '使いにくい';

  @override
  String get settingsLayoutLabel => '表示';

  @override
  String get layoutNameClassic => 'クラシック';

  @override
  String get layoutNameDevice => 'チューナー';

  @override
  String get layoutOfferTitle => '新しい表示が登場';

  @override
  String get layoutOfferMsg =>
      '針のメーター、チューニングランプ、大きなスタートキー。本物のチューナーのような使い心地です。弦をタップすると音が聴けます。';

  @override
  String get layoutOfferTryBtn => '試す';

  @override
  String get layoutOfferNotNowBtn => 'あとで';

  @override
  String get layoutLaterSnack => '新しい表示は、設定からいつでも選べます。';

  @override
  String get layoutSwitchedSnack => '新しい表示に切り替えました。設定からいつでも元に戻せます。';

  @override
  String get layoutSwitchBackBtn => '元に戻す';

  @override
  String get deviceIdleMsg => 'マイクキーを押して開始';

  @override
  String deviceAnnA4(int hz) {
    return '$hz Hz';
  }

  @override
  String get deviceScaleUnit => 'セント';

  @override
  String get deviceBrand => 'HARPIE';

  @override
  String get stringTapHint => 'この弦を鳴らす';

  @override
  String get instrumentQuestionMsg => '選んだ楽器に合わせて弦を表示します。';

  @override
  String get instrumentQuestionOther => 'その他の楽器';

  @override
  String get leverSetupTitle => 'レバーハープの設定';

  @override
  String get leverSetupMsg => 'お使いのハープに合わせて、弦の数と音域を設定してください。';

  @override
  String get leverSetupDoneBtn => '完了';

  @override
  String leverSetupDefaultBtn(int count) {
    return '標準設定を使う（$count弦）';
  }

  @override
  String instrumentChangeSnack(String key) {
    return '「$key」キーか設定から、いつでも変更できます。';
  }
}
