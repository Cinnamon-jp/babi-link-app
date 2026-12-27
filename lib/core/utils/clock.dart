/// 現在時刻を取得する関数型（テスト時の時刻固定・DI 用）。
typedef Clock = DateTime Function();

/// 端末の現在時刻を返すデフォルト実装。
DateTime systemClock() => DateTime.now();
