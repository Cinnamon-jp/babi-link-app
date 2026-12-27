import 'package:flutter/foundation.dart';

import '../../core/constants/analysis_thresholds.dart';

/// お世話記録の不変ドメインモデル。
///
/// 保持・集計ルール（計画書 §3.3）:
/// - おむつ替え履歴は UTC 降順で保持し、同一 UTC ミリ秒のみ重複排除する。
/// - 最新 1 件は 24 時間・48 時間を超えても必ず保持する。
/// - 2 件目以降は 48 時間超過で自動整理し、上限は 200 件。
/// - `trackingStartedAtUtc` は空→非空の瞬間に `nowUtc` を設定し、
///   全リセットまたは最終 1 件取消で空になったときに `null` へクリアする。
@immutable
class CareRecords {
  CareRecords({
    required this.firstLaunchSeeded,
    required this.isSampleData,
    DateTime? trackingStartedAtUtc,
    List<DateTime> diaperTimestampsUtc = const [],
    DateTime? lastFeedingAtUtc,
  })  : trackingStartedAtUtc = trackingStartedAtUtc?.toUtc(),
        diaperTimestampsUtc = List.unmodifiable(
          diaperTimestampsUtc.map((t) => t.toUtc()),
        ),
        lastFeedingAtUtc = lastFeedingAtUtc?.toUtc();

  /// JSON 破損時の安全復旧用デフォルト。
  ///
  /// 再び架空サンプルが復活しないよう `firstLaunchSeeded: true` とする。
  const CareRecords.emptyRecovered()
      : firstLaunchSeeded = true,
        isSampleData = false,
        trackingStartedAtUtc = null,
        diaperTimestampsUtc = const [],
        lastFeedingAtUtc = null;

  final bool firstLaunchSeeded;
  final bool isSampleData;
  final DateTime? trackingStartedAtUtc;
  final List<DateTime> diaperTimestampsUtc;
  final DateTime? lastFeedingAtUtc;

  DateTime? get latestDiaperAtUtc =>
      diaperTimestampsUtc.isEmpty ? null : diaperTimestampsUtc.first;

  int get diaperHistoryCount => diaperTimestampsUtc.length;

  /// おむつ履歴を降順整列・同一 UTC ミリ秒重複排除・48h パージ・200 件上限へ正規化する。
  /// 最新 1 件は 24h / 48h を超えていても必ず保持する。
  static List<DateTime> normalizeDiaperTimestamps(
    Iterable<DateTime> timestamps,
    DateTime nowUtc,
  ) {
    final normalizedNow = nowUtc.toUtc();
    final uniqueByMillis = <int, DateTime>{};
    for (final raw in timestamps) {
      final utc = raw.toUtc();
      uniqueByMillis.putIfAbsent(utc.millisecondsSinceEpoch, () => utc);
    }
    final sorted = uniqueByMillis.values.toList()
      ..sort((a, b) => b.compareTo(a));
    if (sorted.isEmpty) {
      return const [];
    }

    final result = <DateTime>[sorted.first];
    for (var i = 1; i < sorted.length; i++) {
      if (result.length >= AnalysisThresholds.diaperMaxHistoryCount) {
        break;
      }
      final candidate = sorted[i];
      final elapsed = normalizedNow.difference(candidate);
      if (elapsed <= AnalysisThresholds.diaperRetentionWindow) {
        result.add(candidate);
      }
    }
    return List.unmodifiable(result);
  }

  /// 直近 24 時間のおむつ替え回数（`0 <= elapsed <= 24h` を含む）。
  int diaperCountLast24Hours(DateTime nowUtc) {
    final normalizedNow = nowUtc.toUtc();
    var count = 0;
    for (final recorded in diaperTimestampsUtc) {
      final elapsed = normalizedNow.difference(recorded);
      if (!elapsed.isNegative &&
          elapsed <= AnalysisThresholds.diaperCountWindow) {
        count++;
      }
    }
    return count;
  }

  /// 24 時間低回数（<= 2 回）の健康傾向加算を行ってよい追跡状態か判定する。
  bool isTrackingMatureForLowDiaperCount(DateTime nowUtc) {
    final started = trackingStartedAtUtc;
    if (diaperTimestampsUtc.isEmpty || started == null) {
      return false;
    }
    final trackingDuration = nowUtc.toUtc().difference(started.toUtc());
    return trackingDuration >=
        AnalysisThresholds.diaperLowCountMinTrackingDuration;
  }

  /// パージ条件のみを再適用する（起動時・時間経過時・復元時）。
  CareRecords normalize(DateTime nowUtc) {
    final normalized = normalizeDiaperTimestamps(diaperTimestampsUtc, nowUtc);
    final clearedTracking =
        normalized.isEmpty ? null : trackingStartedAtUtc;
    return CareRecords(
      firstLaunchSeeded: firstLaunchSeeded,
      isSampleData: isSampleData,
      trackingStartedAtUtc: clearedTracking,
      diaperTimestampsUtc: normalized,
      lastFeedingAtUtc: lastFeedingAtUtc,
    );
  }

  /// ワンタップ等でおむつ替え記録を 1 件追加する。
  CareRecords recordDiaper(DateTime recordedAtUtc, {required DateTime nowUtc}) {
    final wasEmpty = diaperTimestampsUtc.isEmpty;
    final normalized = normalizeDiaperTimestamps(
      [recordedAtUtc.toUtc(), ...diaperTimestampsUtc],
      nowUtc,
    );
    return CareRecords(
      firstLaunchSeeded: true,
      isSampleData: false,
      trackingStartedAtUtc: wasEmpty ? nowUtc.toUtc() : trackingStartedAtUtc,
      diaperTimestampsUtc: normalized,
      lastFeedingAtUtc: lastFeedingAtUtc,
    );
  }

  /// 最新のおむつ時刻を修正する（空の場合は新規記録として追加）。
  ///
  /// 再ソート後に最新時刻が別記録へ入れ替わった場合は `latestSwapped: true` を返す。
  ({CareRecords records, bool latestSwapped}) editLatestDiaper(
    DateTime newTimeUtc, {
    required DateTime nowUtc,
  }) {
    final targetUtc = newTimeUtc.toUtc();
    if (diaperTimestampsUtc.isEmpty) {
      return (
        records: recordDiaper(targetUtc, nowUtc: nowUtc),
        latestSwapped: false,
      );
    }
    final replaced = [targetUtc, ...diaperTimestampsUtc.skip(1)];
    final normalized = normalizeDiaperTimestamps(replaced, nowUtc);
    final swapped = normalized.isNotEmpty &&
        normalized.first.millisecondsSinceEpoch !=
            targetUtc.millisecondsSinceEpoch;
    return (
      records: CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: trackingStartedAtUtc ?? nowUtc.toUtc(),
        diaperTimestampsUtc: normalized,
        lastFeedingAtUtc: lastFeedingAtUtc,
      ),
      latestSwapped: swapped,
    );
  }

  /// 直近 1 件のおむつ記録を取り消す。空になった場合は `trackingStartedAtUtc` を `null` に戻す。
  CareRecords removeLatestDiaper({required DateTime nowUtc}) {
    if (diaperTimestampsUtc.isEmpty) {
      return this;
    }
    final remaining = normalizeDiaperTimestamps(
      diaperTimestampsUtc.skip(1),
      nowUtc,
    );
    return CareRecords(
      firstLaunchSeeded: true,
      isSampleData: false,
      trackingStartedAtUtc: remaining.isEmpty ? null : trackingStartedAtUtc,
      diaperTimestampsUtc: remaining,
      lastFeedingAtUtc: lastFeedingAtUtc,
    );
  }

  /// おむつ記録をすべてリセットし、追跡開始時刻もクリアする。
  CareRecords resetDiapers() {
    return CareRecords(
      firstLaunchSeeded: true,
      isSampleData: false,
      trackingStartedAtUtc: null,
      diaperTimestampsUtc: const [],
      lastFeedingAtUtc: lastFeedingAtUtc,
    );
  }

  /// 前回のご飯時刻を記録・修正する。
  CareRecords recordFeeding(DateTime recordedAtUtc) {
    return CareRecords(
      firstLaunchSeeded: true,
      isSampleData: false,
      trackingStartedAtUtc: trackingStartedAtUtc,
      diaperTimestampsUtc: diaperTimestampsUtc,
      lastFeedingAtUtc: recordedAtUtc.toUtc(),
    );
  }

  /// 前回のご飯時刻をリセットする。
  CareRecords resetFeeding() {
    return CareRecords(
      firstLaunchSeeded: true,
      isSampleData: false,
      trackingStartedAtUtc: trackingStartedAtUtc,
      diaperTimestampsUtc: diaperTimestampsUtc,
      lastFeedingAtUtc: null,
    );
  }

  CareRecords copyWith({
    bool? firstLaunchSeeded,
    bool? isSampleData,
    DateTime? trackingStartedAtUtc,
    bool clearTrackingStartedAtUtc = false,
    List<DateTime>? diaperTimestampsUtc,
    DateTime? lastFeedingAtUtc,
    bool clearLastFeedingAtUtc = false,
  }) {
    return CareRecords(
      firstLaunchSeeded: firstLaunchSeeded ?? this.firstLaunchSeeded,
      isSampleData: isSampleData ?? this.isSampleData,
      trackingStartedAtUtc: clearTrackingStartedAtUtc
          ? null
          : (trackingStartedAtUtc ?? this.trackingStartedAtUtc),
      diaperTimestampsUtc: diaperTimestampsUtc ?? this.diaperTimestampsUtc,
      lastFeedingAtUtc: clearLastFeedingAtUtc
          ? null
          : (lastFeedingAtUtc ?? this.lastFeedingAtUtc),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CareRecords &&
        other.firstLaunchSeeded == firstLaunchSeeded &&
        other.isSampleData == isSampleData &&
        other.trackingStartedAtUtc == trackingStartedAtUtc &&
        other.lastFeedingAtUtc == lastFeedingAtUtc &&
        listEquals(other.diaperTimestampsUtc, diaperTimestampsUtc);
  }

  @override
  int get hashCode => Object.hash(
        firstLaunchSeeded,
        isSampleData,
        trackingStartedAtUtc,
        lastFeedingAtUtc,
        Object.hashAll(diaperTimestampsUtc),
      );
}
