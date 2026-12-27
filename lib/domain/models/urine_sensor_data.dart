import 'package:flutter/foundation.dart';

import '../../core/constants/analysis_thresholds.dart';

/// 尿センサーの接続状態。
enum SensorConnectionStatus {
  connected('接続済'),
  connecting('接続中'),
  disconnected('未接続'),
  error('エラー');

  const SensorConnectionStatus(this.label);

  final String label;
}

/// 尿センサー各指標の目安範囲判定。
enum UrineMetricStatus {
  low,
  inRange,
  high,
  unknown;

  /// 尿素量用の状態ラベル（医学的断定に見える「正常」「注意」は使用しない）。
  String get ureaLabel => switch (this) {
        UrineMetricStatus.low => '低め',
        UrineMetricStatus.inRange => '目安範囲内',
        UrineMetricStatus.high => '高め（要確認）',
        UrineMetricStatus.unknown => '未取得',
      };

  /// 尿 pH 用の状態ラベル（医学的断定に見える「正常」「注意」は使用しない）。
  String get phLabel => switch (this) {
        UrineMetricStatus.low => '低め（要確認）',
        UrineMetricStatus.inRange => '目安範囲内',
        UrineMetricStatus.high => '高め（要確認）',
        UrineMetricStatus.unknown => '未取得',
      };
}

/// 尿センサーから取得したスナップショット（不変モデル）。
@immutable
class UrineSensorSnapshot {
  UrineSensorSnapshot({
    required this.status,
    required this.ureaPercent,
    required this.ph,
    DateTime? measuredAt,
  }) : measuredAt = measuredAt?.toUtc();

  const UrineSensorSnapshot.disconnected()
      : status = SensorConnectionStatus.disconnected,
        ureaPercent = null,
        ph = null,
        measuredAt = null;

  const UrineSensorSnapshot.error()
      : status = SensorConnectionStatus.error,
        ureaPercent = null,
        ph = null,
        measuredAt = null;

  final SensorConnectionStatus status;
  final double? ureaPercent;
  final double? ph;
  final DateTime? measuredAt;

  /// `measuredAt` が未設定、または 6 時間超経過している場合は鮮度切れとみなす。
  bool isStale(DateTime nowUtc) {
    final measured = measuredAt;
    if (measured == null) {
      return true;
    }
    final elapsed = nowUtc.toUtc().difference(measured.toUtc());
    return elapsed > AnalysisThresholds.urineDataStaleAfter;
  }

  bool isUreaUsable(DateTime nowUtc) {
    final value = ureaPercent;
    return status == SensorConnectionStatus.connected &&
        !isStale(nowUtc) &&
        value != null &&
        value.isFinite;
  }

  bool isPhUsable(DateTime nowUtc) {
    final value = ph;
    return status == SensorConnectionStatus.connected &&
        !isStale(nowUtc) &&
        value != null &&
        value.isFinite;
  }

  UrineMetricStatus ureaStatus(DateTime nowUtc) {
    if (!isUreaUsable(nowUtc)) {
      return UrineMetricStatus.unknown;
    }
    final value = ureaPercent!;
    if (value < AnalysisThresholds.ureaTargetMinPercent) {
      return UrineMetricStatus.low;
    }
    if (value > AnalysisThresholds.ureaTargetMaxPercent) {
      return UrineMetricStatus.high;
    }
    return UrineMetricStatus.inRange;
  }

  UrineMetricStatus phStatus(DateTime nowUtc) {
    if (!isPhUsable(nowUtc)) {
      return UrineMetricStatus.unknown;
    }
    final value = ph!;
    if (value < AnalysisThresholds.phTargetMin) {
      return UrineMetricStatus.low;
    }
    if (value > AnalysisThresholds.phTargetMax) {
      return UrineMetricStatus.high;
    }
    return UrineMetricStatus.inRange;
  }

  UrineSensorSnapshot copyWith({
    SensorConnectionStatus? status,
    double? ureaPercent,
    bool clearUreaPercent = false,
    double? ph,
    bool clearPh = false,
    DateTime? measuredAt,
    bool clearMeasuredAt = false,
  }) {
    return UrineSensorSnapshot(
      status: status ?? this.status,
      ureaPercent: clearUreaPercent ? null : (ureaPercent ?? this.ureaPercent),
      ph: clearPh ? null : (ph ?? this.ph),
      measuredAt:
          clearMeasuredAt ? null : (measuredAt ?? this.measuredAt)?.toUtc(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UrineSensorSnapshot &&
        other.status == status &&
        other.ureaPercent == ureaPercent &&
        other.ph == ph &&
        other.measuredAt == measuredAt;
  }

  @override
  int get hashCode => Object.hash(status, ureaPercent, ph, measuredAt);
}
