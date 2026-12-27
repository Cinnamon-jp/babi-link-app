import 'package:babi_link/data/demo/demo_preset.dart';
import 'package:babi_link/data/services/rule_based_cry_reason_analyzer.dart';
import 'package:babi_link/domain/models/care_records.dart';
import 'package:babi_link/domain/models/cry_analysis.dart';
import 'package:babi_link/domain/models/urine_sensor_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const analyzer = RuleBasedCryReasonAnalyzer();
  final now = DateTime.utc(2026, 12, 27, 12, 0, 0);

  UrineSensorSnapshot normalUrine({DateTime? measuredAt}) =>
      UrineSensorSnapshot(
        status: SensorConnectionStatus.connected,
        ureaPercent: 2.0,
        ph: 6.5,
        measuredAt: measuredAt ?? now.subtract(const Duration(minutes: 10)),
      );

  group('Hamilton normalization (largest remainder)', () {
    test('always sums to 100% and preserves priority tie-break order', () {
      final result = RuleBasedCryReasonAnalyzer.normalizeScores({
        CryReason.health: 1,
        CryReason.hungry: 1,
        CryReason.diaper: 1,
        CryReason.sleepyOrComfort: 0,
      });

      final sum = result.fold<int>(0, (acc, e) => acc + e.percentage);
      expect(sum, 100);
      // 33.333... each -> remaining 1 goes to health by tie-break priority
      expect(result.first.reason, CryReason.health);
      expect(result.first.percentage, 34);
      expect(result[1].reason, CryReason.hungry);
      expect(result[1].percentage, 33);
      expect(result[2].reason, CryReason.diaper);
      expect(result[2].percentage, 33);
      expect(result[3].reason, CryReason.sleepyOrComfort);
      expect(result[3].percentage, 0);
    });

    test('falls back to equal 25% when all scores are 0 or non-finite', () {
      final zeroResult = RuleBasedCryReasonAnalyzer.normalizeScores({
        CryReason.health: 0,
        CryReason.hungry: 0,
        CryReason.diaper: 0,
        CryReason.sleepyOrComfort: 0,
      });
      expect(zeroResult.map((e) => e.percentage).toList(), [25, 25, 25, 25]);
      expect(
        zeroResult.map((e) => e.reason).toList(),
        [
          CryReason.health,
          CryReason.hungry,
          CryReason.diaper,
          CryReason.sleepyOrComfort,
        ],
      );

      final nanResult = RuleBasedCryReasonAnalyzer.normalizeScores({
        CryReason.health: double.nan,
        CryReason.hungry: double.infinity,
        CryReason.diaper: -5.0,
        CryReason.sleepyOrComfort: double.negativeInfinity,
      });
      expect(nanResult.map((e) => e.percentage).toList(), [25, 25, 25, 25]);
    });
  });

  group('RuleBasedCryReasonAnalyzer guards and scoring', () {
    test('does not falsely boost health for 0 diaper records after full reset', () async {
      const empty = CareRecords.emptyRecovered();
      final result = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: normalUrine(),
          careRecords: empty,
          now: now,
        ),
      );

      expect(result.confidence, AnalysisConfidence.limitedData);
      expect(result.missingInputs, containsAll(['おむつ記録', 'ご飯記録']));
      expect(result.topReason.reason, CryReason.sleepyOrComfort);
      expect(
        result.probabilities.fold<int>(0, (acc, e) => acc + e.percentage),
        100,
      );
    });

    test('does not boost health for <=2 diapers when tracking duration < 12h', () async {
      final youngTracking = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: now.subtract(const Duration(hours: 11, minutes: 59)),
        diaperTimestampsUtc: [now.subtract(const Duration(hours: 1))],
        lastFeedingAtUtc: now.subtract(const Duration(hours: 1)),
      );
      final youngResult = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: normalUrine(),
          careRecords: youngTracking,
          now: now,
        ),
      );
      final youngHealth = youngResult.probabilities
          .firstWhere((p) => p.reason == CryReason.health)
          .percentage;
      expect(youngHealth, 0);

      final matureTracking = youngTracking.copyWith(
        trackingStartedAtUtc: now.subtract(const Duration(hours: 12)),
      );
      final matureResult = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: normalUrine(),
          careRecords: matureTracking,
          now: now,
        ),
      );
      final matureHealth = matureResult.probabilities
          .firstWhere((p) => p.reason == CryReason.health)
          .percentage;
      expect(matureHealth, greaterThan(0));
    });

    test('marks urine data stale after 6 hours and excludes it from health score', () async {
      final records = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: now.subtract(const Duration(hours: 15)),
        diaperTimestampsUtc: [
          now.subtract(const Duration(hours: 1)),
          now.subtract(const Duration(hours: 5)),
          now.subtract(const Duration(hours: 10)),
        ],
        lastFeedingAtUtc: now.subtract(const Duration(hours: 1)),
      );
      final staleSensor = UrineSensorSnapshot(
        status: SensorConnectionStatus.connected,
        ureaPercent: 4.5,
        ph: 8.4,
        measuredAt: now.subtract(const Duration(hours: 6, seconds: 1)),
      );

      final result = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: staleSensor,
          careRecords: records,
          now: now,
        ),
      );

      expect(result.confidence, AnalysisConfidence.limitedData);
      expect(result.missingInputs, contains('尿データ（鮮度低下）'));
      expect(
        result.probabilities
            .firstWhere((p) => p.reason == CryReason.health)
            .percentage,
        0,
      );
    });

    test('weights high urea (concentrated) much higher than low urea (diluted)', () async {
      final records = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: now.subtract(const Duration(hours: 15)),
        diaperTimestampsUtc: [
          now.subtract(const Duration(hours: 1)),
          now.subtract(const Duration(hours: 5)),
          now.subtract(const Duration(hours: 10)),
        ],
        lastFeedingAtUtc: now.subtract(const Duration(hours: 1)),
      );
      final lowResult = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: UrineSensorSnapshot(
            status: SensorConnectionStatus.connected,
            ureaPercent: 0.4,
            ph: 6.4,
            measuredAt: now,
          ),
          careRecords: records,
          now: now,
        ),
      );
      final highResult = await analyzer.analyze(
        CryAnalysisInput(
          urineSensor: UrineSensorSnapshot(
            status: SensorConnectionStatus.connected,
            ureaPercent: 3.6,
            ph: 6.4,
            measuredAt: now,
          ),
          careRecords: records,
          now: now,
        ),
      );

      final lowHealth = lowResult.probabilities
          .firstWhere((p) => p.reason == CryReason.health)
          .percentage;
      final highHealth = highResult.probabilities
          .firstWhere((p) => p.reason == CryReason.health)
          .percentage;
      expect(highHealth, greaterThan(lowHealth));
    });

    test('all 4 demo presets produce their expected top reason', () async {
      final expected = {
        DemoPresetType.hungry: CryReason.hungry,
        DemoPresetType.diaper: CryReason.diaper,
        DemoPresetType.urineOutOfRange: CryReason.health,
        DemoPresetType.sleepyOrComfort: CryReason.sleepyOrComfort,
      };
      for (final entry in expected.entries) {
        final bundle = buildDemoPreset(entry.key, nowUtc: now);
        final result = await analyzer.analyze(
          CryAnalysisInput(
            urineSensor: bundle.urineSnapshot,
            careRecords: bundle.careRecords,
            now: now,
          ),
        );
        expect(result.topReason.reason, entry.value, reason: entry.key.label);
        expect(
          result.probabilities.fold<int>(0, (acc, e) => acc + e.percentage),
          100,
        );
      }
    });
  });
}
