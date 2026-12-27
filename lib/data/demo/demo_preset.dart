import '../../domain/models/care_records.dart';
import '../../domain/models/urine_sensor_data.dart';

/// デモ用プリセットシナリオ（4 種）。
enum DemoPresetType {
  hungry(
    label: '空腹',
    description: '前回のご飯から 4 時間経過した状態',
  ),
  diaper(
    label: 'おむつ不快',
    description: '前回のおむつ替えから 3 時間 45 分経過した状態',
  ),
  urineOutOfRange(
    label: '尿データ目安外（要確認）',
    description: '尿素量・pH が仮目安範囲より高めの状態',
  ),
  sleepyOrComfort(
    label: '眠い・甘えたい',
    description: 'ご飯・おむつ・尿データがすべて落ち着いた状態',
  );

  const DemoPresetType({
    required this.label,
    required this.description,
  });

  final String label;
  final String description;
}

/// シードまたはプリセットで投入するデータセット。
class DemoDataBundle {
  const DemoDataBundle({
    required this.careRecords,
    required this.urineSnapshot,
  });

  final CareRecords careRecords;
  final UrineSensorSnapshot urineSnapshot;
}

/// 初回起動時シードデータを生成する（`nowUtc` 相対・計画書 §1.3）。
DemoDataBundle buildInitialSeed({required DateTime nowUtc}) {
  final base = nowUtc.toUtc();
  final trackingStart = base.subtract(const Duration(hours: 15));
  return DemoDataBundle(
    careRecords: CareRecords(
      firstLaunchSeeded: true,
      isSampleData: true,
      trackingStartedAtUtc: trackingStart,
      diaperTimestampsUtc: [
        base.subtract(const Duration(hours: 1, minutes: 30)),
        base.subtract(const Duration(hours: 5)),
        base.subtract(const Duration(hours: 10)),
        trackingStart,
      ],
      lastFeedingAtUtc: base.subtract(const Duration(hours: 2, minutes: 15)),
    ),
    urineSnapshot: UrineSensorSnapshot(
      status: SensorConnectionStatus.connected,
      ureaPercent: 2.0,
      ph: 6.4,
      measuredAt: base.subtract(const Duration(minutes: 20)),
    ),
  );
}

/// 指定されたデモプリセットのデータを生成する（`isSampleData: true`・`measuredAt = nowUtc`）。
DemoDataBundle buildDemoPreset(
  DemoPresetType preset, {
  required DateTime nowUtc,
}) {
  final base = nowUtc.toUtc();
  switch (preset) {
    case DemoPresetType.hungry:
      final start = base.subtract(const Duration(hours: 14));
      return DemoDataBundle(
        careRecords: CareRecords(
          firstLaunchSeeded: true,
          isSampleData: true,
          trackingStartedAtUtc: start,
          diaperTimestampsUtc: [
            base.subtract(const Duration(minutes: 45)),
            base.subtract(const Duration(hours: 4)),
            base.subtract(const Duration(hours: 8)),
            start,
          ],
          lastFeedingAtUtc: base.subtract(const Duration(hours: 4)),
        ),
        urineSnapshot: UrineSensorSnapshot(
          status: SensorConnectionStatus.connected,
          ureaPercent: 2.0,
          ph: 6.4,
          measuredAt: base,
        ),
      );
    case DemoPresetType.diaper:
      final start = base.subtract(const Duration(hours: 18));
      return DemoDataBundle(
        careRecords: CareRecords(
          firstLaunchSeeded: true,
          isSampleData: true,
          trackingStartedAtUtc: start,
          diaperTimestampsUtc: [
            base.subtract(const Duration(hours: 3, minutes: 45)),
            base.subtract(const Duration(hours: 8)),
            base.subtract(const Duration(hours: 13)),
            start,
          ],
          lastFeedingAtUtc: base.subtract(const Duration(minutes: 45)),
        ),
        urineSnapshot: UrineSensorSnapshot(
          status: SensorConnectionStatus.connected,
          ureaPercent: 2.0,
          ph: 6.4,
          measuredAt: base,
        ),
      );
    case DemoPresetType.urineOutOfRange:
      final start = base.subtract(const Duration(hours: 16));
      return DemoDataBundle(
        careRecords: CareRecords(
          firstLaunchSeeded: true,
          isSampleData: true,
          trackingStartedAtUtc: start,
          diaperTimestampsUtc: [
            base.subtract(const Duration(hours: 1)),
            base.subtract(const Duration(hours: 5)),
            base.subtract(const Duration(hours: 10)),
            start,
          ],
          lastFeedingAtUtc: base.subtract(const Duration(hours: 1)),
        ),
        urineSnapshot: UrineSensorSnapshot(
          status: SensorConnectionStatus.connected,
          ureaPercent: 3.9,
          ph: 8.0,
          measuredAt: base,
        ),
      );
    case DemoPresetType.sleepyOrComfort:
      final start = base.subtract(const Duration(hours: 14));
      return DemoDataBundle(
        careRecords: CareRecords(
          firstLaunchSeeded: true,
          isSampleData: true,
          trackingStartedAtUtc: start,
          diaperTimestampsUtc: [
            base.subtract(const Duration(minutes: 30)),
            base.subtract(const Duration(hours: 4)),
            base.subtract(const Duration(hours: 8)),
            start,
          ],
          lastFeedingAtUtc: base.subtract(const Duration(minutes: 40)),
        ),
        urineSnapshot: UrineSensorSnapshot(
          status: SensorConnectionStatus.connected,
          ureaPercent: 2.0,
          ph: 6.5,
          measuredAt: base,
        ),
      );
  }
}
