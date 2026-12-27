import 'package:babi_link/core/constants/analysis_thresholds.dart';
import 'package:babi_link/domain/models/care_records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 27, 12, 0, 0);

  group('CareRecords normalization and boundaries', () {
    test('counts 24h window inclusively at 0 and 24h, excluding >24h and future', () {
      final records = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: now.subtract(const Duration(hours: 30)),
        diaperTimestampsUtc: [
          now.add(const Duration(seconds: 1)), // 未来 -> 除外
          now, // 0秒 -> 含む
          now.subtract(const Duration(hours: 12)), // 12h -> 含む
          now.subtract(const Duration(hours: 24)), // ちょうど24h -> 含む
          now.subtract(const Duration(hours: 24, seconds: 1)), // 24h+1s -> 除外
        ],
      );

      expect(records.diaperCountLast24Hours(now), 3);
    });

    test('deduplicates strictly by identical UTC millisecond and keeps distinct seconds', () {
      final t1 = DateTime.utc(2026, 12, 27, 11, 0, 0, 100);
      final t1DupLocal = t1.toLocal();
      final t2 = DateTime.utc(2026, 12, 27, 11, 0, 0, 101);
      final t3 = DateTime.utc(2026, 12, 27, 11, 0, 1, 100);

      final normalized =
          CareRecords.normalizeDiaperTimestamps([t1, t1DupLocal, t2, t3], now);

      expect(normalized, [t3, t2, t1]);
    });

    test('always preserves latest entry even older than 48h, purges older entries >48h', () {
      final latestOld = now.subtract(const Duration(hours: 60));
      final secondOld = now.subtract(const Duration(hours: 72));
      final normalized =
          CareRecords.normalizeDiaperTimestamps([secondOld, latestOld], now);

      expect(normalized, [latestOld]);

      final recent = now.subtract(const Duration(hours: 2));
      final exact48h = now.subtract(const Duration(hours: 48));
      final over48h = now.subtract(const Duration(hours: 48, seconds: 1));
      final normalized2 = CareRecords.normalizeDiaperTimestamps(
        [recent, exact48h, over48h],
        now,
      );

      expect(normalized2, [recent, exact48h]);
    });

    test('caps diaper history at 200 entries descending', () {
      final list = List.generate(
        250,
        (index) => now.subtract(Duration(minutes: index)),
      );
      final normalized = CareRecords.normalizeDiaperTimestamps(list, now);

      expect(normalized.length, AnalysisThresholds.diaperMaxHistoryCount);
      expect(normalized.first, now);
      expect(
        normalized.last,
        now.subtract(const Duration(minutes: 199)),
      );
    });
  });

  group('CareRecords mutations and trackingStartedAtUtc', () {
    test('sets trackingStartedAtUtc on empty -> non-empty and clears on last removal or reset', () {
      const empty = CareRecords.emptyRecovered();
      expect(empty.trackingStartedAtUtc, isNull);

      final first = empty.recordDiaper(
        now.subtract(const Duration(hours: 1)),
        nowUtc: now,
      );
      expect(first.trackingStartedAtUtc, now);
      expect(first.isSampleData, isFalse);

      final later = now.add(const Duration(hours: 2));
      final second = first.recordDiaper(later, nowUtc: later);
      expect(second.trackingStartedAtUtc, now);
      expect(second.diaperHistoryCount, 2);

      final removedOne = second.removeLatestDiaper(nowUtc: later);
      expect(removedOne.diaperHistoryCount, 1);
      expect(removedOne.trackingStartedAtUtc, now);

      final removedLast = removedOne.removeLatestDiaper(nowUtc: later);
      expect(removedLast.diaperTimestampsUtc, isEmpty);
      expect(removedLast.trackingStartedAtUtc, isNull);

      final resetResult = second.resetDiapers();
      expect(resetResult.diaperTimestampsUtc, isEmpty);
      expect(resetResult.trackingStartedAtUtc, isNull);
      expect(resetResult.isSampleData, isFalse);
    });

    test('editLatestDiaper reports latestSwapped when re-sorting promotes another record', () {
      final tLatest = now.subtract(const Duration(hours: 1));
      final tSecond = now.subtract(const Duration(hours: 3));
      final records = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: true,
        trackingStartedAtUtc: tSecond,
        diaperTimestampsUtc: [tLatest, tSecond],
      );

      final edited = records.editLatestDiaper(
        now.subtract(const Duration(hours: 5)),
        nowUtc: now,
      );

      expect(edited.latestSwapped, isTrue);
      expect(edited.records.latestDiaperAtUtc, tSecond);
      expect(edited.records.isSampleData, isFalse);

      final editedStay = records.editLatestDiaper(
        now.subtract(const Duration(hours: 2)),
        nowUtc: now,
      );
      expect(editedStay.latestSwapped, isFalse);
      expect(
        editedStay.records.latestDiaperAtUtc,
        now.subtract(const Duration(hours: 2)),
      );
    });
  });
}
