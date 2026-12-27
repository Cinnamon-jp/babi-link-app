/// BabiLink の分析・表示・保持期間・永続化に関わる閾値と定数を一元管理する。
///
/// 尿素量（%）のレンジおよび目安範囲は現時点では仮の定義であり、
/// 将来センサー仕様（例: mg/dL など）が確定した際にここを差し替える想定。
abstract final class AnalysisThresholds {
  // --- 尿素量（仮仕様: %） ---
  static const double ureaDisplayMinPercent = 0.0;
  static const double ureaDisplayMaxPercent = 5.0;
  static const double ureaTargetMinPercent = 1.0;
  static const double ureaTargetMaxPercent = 3.0;
  static const double ureaSliderStepPercent = 0.1;

  // --- 尿 pH（仮仕様） ---
  static const double phDisplayMin = 4.5;
  static const double phDisplayMax = 8.5;
  static const double phTargetMin = 5.5;
  static const double phTargetMax = 7.5;
  static const double phSliderStep = 0.1;

  // --- 鮮度・保持期間・集計境界 ---
  static const Duration urineDataStaleAfter = Duration(hours: 6);
  static const Duration diaperCountWindow = Duration(hours: 24);
  static const Duration diaperRetentionWindow = Duration(hours: 48);
  static const int diaperMaxHistoryCount = 200;
  static const Duration diaperLowCountMinTrackingDuration = Duration(hours: 12);
  static const int diaperLowCountThreshold = 2;

  // --- ルールベース仮分析スコアパラメータ ---
  static const Duration hungryRisingStart = Duration(hours: 2);
  static const Duration hungryHighStart = Duration(minutes: 210); // 3.5時間
  static const Duration diaperRisingStart = Duration(hours: 2);
  static const Duration diaperHighStart = Duration(hours: 3);

  static const double hungryMaxRisingScore = 30.0;
  static const double hungryHighBaseScore = 40.0;
  static const double hungryHighSlopePerHour = 18.0;
  static const double hungryMaxScore = 95.0;

  static const double diaperMaxRisingScore = 28.0;
  static const double diaperHighBaseScore = 42.0;
  static const double diaperHighSlopePerHour = 20.0;
  static const double diaperMaxScore = 95.0;

  /// 尿素量の上限超過（濃縮傾向）は大きく、下限未満（希釈傾向）は軽微に加算する。
  static const double healthUreaHighBaseScore = 35.0;
  static const double healthUreaHighPerPercent = 30.0;
  static const double healthUreaLowBaseScore = 8.0;
  static const double healthUreaLowPerPercent = 10.0;

  static const double healthPhOutOfRangeBaseScore = 25.0;
  static const double healthPhOutOfRangePerUnit = 35.0;

  /// 追跡開始から 12 時間以上経過し、かつおむつ履歴が 1 件以上ある場合の低回数加算。
  static const double healthLowDiaperCountScore = 15.0;
  static const double healthMaxScore = 120.0;

  /// 他 3 要因が落ち着いているときに相対的に最有力となるベースライン。
  static const double sleepyOrComfortBaselineScore = 25.0;

  // --- UI 操作・レスポンシブ境界 ---
  static const Duration quickRecordDebounce = Duration(seconds: 2);
  static const double compactHeightBreakpoint = 480.0;
  static const double minTapTargetSize = 48.0;
  static const double quickRecordButtonMinHeight = 52.0;

  // --- 永続化キー・スキーマバージョン ---
  static const int storageSchemaVersion = 1;
  static const String careRecordsStorageKey = 'babi_link_care_records_v1';
  static const String settingsStorageKey = 'babi_link_settings_v1';
  static const String mockSensorStorageKey = 'babi_link_mock_sensor_v1';
}
