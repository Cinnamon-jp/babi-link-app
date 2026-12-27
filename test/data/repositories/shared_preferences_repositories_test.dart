import 'dart:convert';

import 'package:babi_link/core/constants/analysis_thresholds.dart';
import 'package:babi_link/data/repositories/mock_urine_sensor_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_care_record_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_settings_repository.dart';
import 'package:babi_link/domain/models/app_settings.dart';
import 'package:babi_link/domain/models/care_records.dart';
import 'package:babi_link/domain/models/urine_sensor_data.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixedNow = DateTime.utc(2026, 12, 27, 12, 0, 0);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SharedPreferencesCareRecordRepository', () {
    test('returns null on first launch when key is absent', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => fixedNow,
      );
      expect(await repo.load(), isNull);
    });

    test('saves UTC ISO-8601 Z strings and restores accurately across restarts', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => fixedNow,
      );
      final original = CareRecords(
        firstLaunchSeeded: true,
        isSampleData: false,
        trackingStartedAtUtc: fixedNow.subtract(const Duration(hours: 15)),
        diaperTimestampsUtc: [
          fixedNow.subtract(const Duration(hours: 1)),
          fixedNow.subtract(const Duration(hours: 4)),
        ],
        lastFeedingAtUtc: fixedNow.subtract(const Duration(hours: 2)),
      );
      await repo.save(original);

      final raw = prefs.getString(AnalysisThresholds.careRecordsStorageKey)!;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], AnalysisThresholds.storageSchemaVersion);
      expect((decoded['trackingStartedAtUtc'] as String).endsWith('Z'), isTrue);
      expect(
        (decoded['lastFeedingAtUtc'] as String).endsWith('Z'),
        isTrue,
      );
      expect(
        ((decoded['diaperTimestampsUtc'] as List).first as String).endsWith('Z'),
        isTrue,
      );

      final restored = await SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => fixedNow,
      ).load();
      expect(restored, original);
    });

    test('recovers corrupt JSON to firstLaunchSeeded=true empty state', () async {
      SharedPreferences.setMockInitialValues({
        AnalysisThresholds.careRecordsStorageKey: '{not valid json',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => fixedNow,
      );
      final recovered = await repo.load();

      expect(recovered, isNotNull);
      expect(recovered!.firstLaunchSeeded, isTrue);
      expect(recovered.isSampleData, isFalse);
      expect(recovered.trackingStartedAtUtc, isNull);
      expect(recovered.diaperTimestampsUtc, isEmpty);
      expect(recovered.lastFeedingAtUtc, isNull);
    });

    test('skips only invalid timestamp strings in array', () async {
      final validTime = fixedNow.subtract(const Duration(hours: 1));
      SharedPreferences.setMockInitialValues({
        AnalysisThresholds.careRecordsStorageKey: jsonEncode({
          'schemaVersion': 1,
          'firstLaunchSeeded': true,
          'isSampleData': false,
          'trackingStartedAtUtc': 'bad-date',
          'diaperTimestampsUtc': ['invalid', validTime.toIso8601String(), 123],
          'lastFeedingAtUtc': 'also-bad',
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final loaded = await SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => fixedNow,
      ).load();

      expect(loaded!.diaperTimestampsUtc, [validTime]);
      expect(loaded.trackingStartedAtUtc, isNull);
      expect(loaded.lastFeedingAtUtc, isNull);
    });
  });

  group('SharedPreferencesSettingsRepository', () {
    test('persists and restores all 3 ThemeMode options', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesSettingsRepository(prefs: prefs);

      expect((await repo.load()).themeMode, ThemeMode.system);
      for (final mode in ThemeMode.values) {
        await repo.save(AppSettings(themeMode: mode));
        expect((await repo.load()).themeMode, mode);
      }
    });
  });

  group('MockUrineSensorRepository', () {
    test('persists mock urine values to babi_link_mock_sensor_v1 and updates measuredAt', () async {
      var now = fixedNow;
      final prefs = await SharedPreferences.getInstance();
      final repo = MockUrineSensorRepository(
        prefs: prefs,
        clock: () => now,
      );
      final fallback = UrineSensorSnapshot(
        status: SensorConnectionStatus.connected,
        ureaPercent: 2.0,
        ph: 6.4,
        measuredAt: fixedNow.subtract(const Duration(minutes: 20)),
      );
      await repo.initialize(fallbackSnapshot: fallback);
      expect(repo.current, fallback);

      now = fixedNow.add(const Duration(minutes: 5));
      await repo.updateValues(ureaPercent: 3.4, ph: 7.9);
      expect(repo.current.ureaPercent, 3.4);
      expect(repo.current.ph, 7.9);
      expect(repo.current.measuredAt, now);

      // 再起動を模擬して復元確認
      final restarted = MockUrineSensorRepository(
        prefs: prefs,
        clock: () => now,
      );
      await restarted.initialize(fallbackSnapshot: fallback);
      expect(restarted.current.ureaPercent, 3.4);
      expect(restarted.current.ph, 7.9);
      expect(restarted.current.measuredAt, now);

      // 未接続 -> 接続済切替で measuredAt 更新
      now = fixedNow.add(const Duration(minutes: 10));
      await restarted.setConnectionStatus(SensorConnectionStatus.disconnected);
      expect(restarted.current.status, SensorConnectionStatus.disconnected);
      await restarted.setConnectionStatus(SensorConnectionStatus.connected);
      expect(restarted.current.status, SensorConnectionStatus.connected);
      expect(restarted.current.measuredAt, now);

      await repo.dispose();
      await restarted.dispose();
    });
  });
}
