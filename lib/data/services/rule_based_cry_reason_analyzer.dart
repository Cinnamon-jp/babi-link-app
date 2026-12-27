import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../domain/models/cry_analysis.dart';
import '../../domain/models/urine_sensor_data.dart';
import '../../domain/services/cry_reason_analyzer.dart';

/// 4 要素（尿素量・pH・おむつ経過/24h回数・ご飯経過）から確率を算出する
/// 仮ルールベース分析器。
///
/// 正規化は最大剰余法（Hamilton 法）を用い、合計 100%・順位逆転なしを保証する。
class RuleBasedCryReasonAnalyzer implements CryReasonAnalyzer {
  const RuleBasedCryReasonAnalyzer();

  @override
  Future<CryAnalysisResult> analyze(CryAnalysisInput input) async {
    final nowUtc = input.now.toUtc();
    final missingInputs = <String>[];

    final hungryScore = _computeHungryScore(
      input.careRecords.lastFeedingAtUtc,
      nowUtc,
      missingInputs,
    );
    final diaperScore = _computeDiaperScore(
      input.careRecords.latestDiaperAtUtc,
      nowUtc,
      missingInputs,
    );
    final healthScore = _computeHealthScore(
      input: input,
      nowUtc: nowUtc,
      missingInputs: missingInputs,
    );
    const sleepyScore = AnalysisThresholds.sleepyOrComfortBaselineScore;

    final rawScores = <CryReason, double>{
      CryReason.health: _sanitizeScore(healthScore),
      CryReason.hungry: _sanitizeScore(hungryScore),
      CryReason.diaper: _sanitizeScore(diaperScore),
      CryReason.sleepyOrComfort: _sanitizeScore(sleepyScore),
    };

    final probabilities = normalizeScores(rawScores);
    final confidence = missingInputs.isEmpty
        ? AnalysisConfidence.normal
        : AnalysisConfidence.limitedData;

    return CryAnalysisResult(
      probabilities: probabilities,
      confidence: confidence,
      missingInputs: missingInputs,
    );
  }

  double _computeHungryScore(
    DateTime? lastFeedingAtUtc,
    DateTime nowUtc,
    List<String> missingInputs,
  ) {
    if (lastFeedingAtUtc == null) {
      missingInputs.add('ご飯記録');
      return 0.0;
    }
    final elapsed = nowUtc.difference(lastFeedingAtUtc.toUtc());
    if (elapsed.isNegative || elapsed <= AnalysisThresholds.hungryRisingStart) {
      return 0.0;
    }
    if (elapsed < AnalysisThresholds.hungryHighStart) {
      final spanMinutes =
          (AnalysisThresholds.hungryHighStart -
                  AnalysisThresholds.hungryRisingStart)
              .inMinutes;
      final progressedMinutes =
          (elapsed - AnalysisThresholds.hungryRisingStart).inMinutes;
      final ratio = spanMinutes > 0 ? progressedMinutes / spanMinutes : 0.0;
      return ratio * AnalysisThresholds.hungryMaxRisingScore;
    }
    final hoursPastHigh =
        (elapsed - AnalysisThresholds.hungryHighStart).inMinutes / 60.0;
    return math.min(
      AnalysisThresholds.hungryMaxScore,
      AnalysisThresholds.hungryHighBaseScore +
          hoursPastHigh * AnalysisThresholds.hungryHighSlopePerHour,
    );
  }

  double _computeDiaperScore(
    DateTime? latestDiaperAtUtc,
    DateTime nowUtc,
    List<String> missingInputs,
  ) {
    if (latestDiaperAtUtc == null) {
      missingInputs.add('おむつ記録');
      return 0.0;
    }
    final elapsed = nowUtc.difference(latestDiaperAtUtc.toUtc());
    if (elapsed.isNegative || elapsed <= AnalysisThresholds.diaperRisingStart) {
      return 0.0;
    }
    if (elapsed < AnalysisThresholds.diaperHighStart) {
      final spanMinutes =
          (AnalysisThresholds.diaperHighStart -
                  AnalysisThresholds.diaperRisingStart)
              .inMinutes;
      final progressedMinutes =
          (elapsed - AnalysisThresholds.diaperRisingStart).inMinutes;
      final ratio = spanMinutes > 0 ? progressedMinutes / spanMinutes : 0.0;
      return ratio * AnalysisThresholds.diaperMaxRisingScore;
    }
    final hoursPastHigh =
        (elapsed - AnalysisThresholds.diaperHighStart).inMinutes / 60.0;
    return math.min(
      AnalysisThresholds.diaperMaxScore,
      AnalysisThresholds.diaperHighBaseScore +
          hoursPastHigh * AnalysisThresholds.diaperHighSlopePerHour,
    );
  }

  double _computeHealthScore({
    required CryAnalysisInput input,
    required DateTime nowUtc,
    required List<String> missingInputs,
  }) {
    var score = 0.0;
    final sensor = input.urineSensor;

    if (sensor.status != SensorConnectionStatus.connected) {
      missingInputs.add('尿データ');
    } else if (sensor.isStale(nowUtc)) {
      missingInputs.add('尿データ（鮮度低下）');
    } else {
      final urea = sensor.ureaPercent;
      final ph = sensor.ph;
      final hasValidUrea = urea != null && urea.isFinite;
      final hasValidPh = ph != null && ph.isFinite;
      if (!hasValidUrea || !hasValidPh) {
        missingInputs.add('尿データ');
      }

      if (hasValidUrea) {
        if (urea > AnalysisThresholds.ureaTargetMaxPercent) {
          final excess = urea - AnalysisThresholds.ureaTargetMaxPercent;
          score += AnalysisThresholds.healthUreaHighBaseScore +
              excess * AnalysisThresholds.healthUreaHighPerPercent;
        } else if (urea < AnalysisThresholds.ureaTargetMinPercent) {
          final deficit = AnalysisThresholds.ureaTargetMinPercent - urea;
          score += AnalysisThresholds.healthUreaLowBaseScore +
              deficit * AnalysisThresholds.healthUreaLowPerPercent;
        }
      }

      if (hasValidPh) {
        if (ph < AnalysisThresholds.phTargetMin) {
          final diff = AnalysisThresholds.phTargetMin - ph;
          score += AnalysisThresholds.healthPhOutOfRangeBaseScore +
              diff * AnalysisThresholds.healthPhOutOfRangePerUnit;
        } else if (ph > AnalysisThresholds.phTargetMax) {
          final diff = ph - AnalysisThresholds.phTargetMax;
          score += AnalysisThresholds.healthPhOutOfRangeBaseScore +
              diff * AnalysisThresholds.healthPhOutOfRangePerUnit;
        }
      }
    }

    // 記録 0 件または追跡開始 12 時間未満のあいだは低回数による誤爆を防止する。
    final records = input.careRecords;
    if (records.isTrackingMatureForLowDiaperCount(nowUtc)) {
      final count24h = records.diaperCountLast24Hours(nowUtc);
      if (count24h <= AnalysisThresholds.diaperLowCountThreshold) {
        score += AnalysisThresholds.healthLowDiaperCountScore;
      }
    }

    return math.min(AnalysisThresholds.healthMaxScore, score);
  }

  static double _sanitizeScore(double value) {
    if (!value.isFinite || value <= 0) {
      return 0.0;
    }
    return value;
  }

  /// 最大剰余法（Hamilton 法）でスコアを整数パーセント（合計 100%）へ正規化する。
  ///
  /// 合計が 0 以下または非有限数の場合は各 25% の均等配分へフォールバックする。
  /// タイブレーク優先順位: `health > hungry > diaper > sleepyOrComfort`。
  @visibleForTesting
  static List<CryReasonProbability> normalizeScores(
    Map<CryReason, double> scores,
  ) {
    const orderedReasons = [
      CryReason.health,
      CryReason.hungry,
      CryReason.diaper,
      CryReason.sleepyOrComfort,
    ];

    final sanitized = <CryReason, double>{
      for (final reason in orderedReasons)
        reason: _sanitizeScore(scores[reason] ?? 0.0),
    };

    var total = 0.0;
    for (final value in sanitized.values) {
      total += value;
    }

    if (!total.isFinite || total <= 0.0) {
      return orderedReasons
          .map((reason) => CryReasonProbability(reason: reason, percentage: 25))
          .toList(growable: false);
    }

    final allocations = <CryReason, int>{};
    final remainders = <({CryReason reason, double fraction})>[];
    var floorSum = 0;

    for (final reason in orderedReasons) {
      final raw = sanitized[reason]! / total * 100.0;
      final floored = raw.floor();
      allocations[reason] = floored;
      floorSum += floored;
      remainders.add((reason: reason, fraction: raw - floored));
    }

    remainders.sort((a, b) {
      final fracCompare = b.fraction.compareTo(a.fraction);
      if (fracCompare != 0) return fracCompare;
      return a.reason.tieBreakPriority.compareTo(b.reason.tieBreakPriority);
    });

    final remaining = 100 - floorSum;
    for (var i = 0; i < remaining; i++) {
      final reason = remainders[i % remainders.length].reason;
      allocations[reason] = (allocations[reason] ?? 0) + 1;
    }

    final result = orderedReasons
        .map(
          (reason) => CryReasonProbability(
            reason: reason,
            percentage: allocations[reason] ?? 0,
          ),
        )
        .toList();

    result.sort((a, b) {
      final pctCompare = b.percentage.compareTo(a.percentage);
      if (pctCompare != 0) return pctCompare;
      return a.reason.tieBreakPriority.compareTo(b.reason.tieBreakPriority);
    });

    return List.unmodifiable(result);
  }
}
