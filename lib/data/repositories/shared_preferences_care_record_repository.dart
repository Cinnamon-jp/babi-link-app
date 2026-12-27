import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/utils/clock.dart';
import '../../domain/models/care_records.dart';
import '../../domain/repositories/care_record_repository.dart';

/// `SharedPreferences` を用いたお世話記録永続化実装（JSON + schemaVersion + UTC）。
class SharedPreferencesCareRecordRepository implements CareRecordRepository {
  SharedPreferencesCareRecordRepository({
    required this._prefs,
    Clock? clock,
  }) : _clock = clock ?? systemClock;

  final SharedPreferences _prefs;
  final Clock _clock;

  @override
  Future<CareRecords?> load() async {
    final raw = _prefs.getString(AnalysisThresholds.careRecordsStorageKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return const CareRecords.emptyRecovered();
      }

      final firstLaunchSeeded = decoded['firstLaunchSeeded'] is bool
          ? decoded['firstLaunchSeeded'] as bool
          : true;
      final isSampleData = decoded['isSampleData'] is bool
          ? decoded['isSampleData'] as bool
          : false;

      final rawTracking = decoded['trackingStartedAtUtc'];
      final trackingStartedAtUtc = rawTracking is String
          ? DateTime.tryParse(rawTracking)?.toUtc()
          : null;

      final parsedDiapers = <DateTime>[];
      final rawDiapers = decoded['diaperTimestampsUtc'];
      if (rawDiapers is List) {
        for (final entry in rawDiapers) {
          if (entry is String) {
            final parsed = DateTime.tryParse(entry)?.toUtc();
            if (parsed != null) {
              parsedDiapers.add(parsed);
            }
          }
        }
      }

      final rawFeeding = decoded['lastFeedingAtUtc'];
      final lastFeedingAtUtc = rawFeeding is String
          ? DateTime.tryParse(rawFeeding)?.toUtc()
          : null;

      final nowUtc = _clock().toUtc();
      final normalizedDiapers =
          CareRecords.normalizeDiaperTimestamps(parsedDiapers, nowUtc);

      return CareRecords(
        firstLaunchSeeded: firstLaunchSeeded,
        isSampleData: isSampleData,
        trackingStartedAtUtc:
            normalizedDiapers.isEmpty ? null : trackingStartedAtUtc,
        diaperTimestampsUtc: normalizedDiapers,
        lastFeedingAtUtc: lastFeedingAtUtc,
      );
    } on FormatException {
      return const CareRecords.emptyRecovered();
    }
  }

  @override
  Future<void> save(CareRecords records) async {
    final payload = <String, Object?>{
      'schemaVersion': AnalysisThresholds.storageSchemaVersion,
      'firstLaunchSeeded': records.firstLaunchSeeded,
      'isSampleData': records.isSampleData,
      'trackingStartedAtUtc':
          records.trackingStartedAtUtc?.toUtc().toIso8601String(),
      'diaperTimestampsUtc': records.diaperTimestampsUtc
          .map((t) => t.toUtc().toIso8601String())
          .toList(growable: false),
      'lastFeedingAtUtc':
          records.lastFeedingAtUtc?.toUtc().toIso8601String(),
    };
    await _prefs.setString(
      AnalysisThresholds.careRecordsStorageKey,
      jsonEncode(payload),
    );
  }
}
