import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/utils/clock.dart';
import '../../domain/models/urine_sensor_data.dart';
import '../../domain/repositories/urine_sensor_repository.dart';

/// デモ・モック用の尿センサー操作インターフェース（ドメイン契約から分離）。
abstract interface class DemoSensorControl {
  /// 尿素量・pH を更新し、`measuredAtUtc` を更新する（テスト用に任意時刻を注入可）。
  Future<void> updateValues({
    double? ureaPercent,
    double? ph,
    DateTime? measuredAt,
  });

  /// 接続状態を切り替える。`connected` 切替時は `measuredAtUtc` を更新する。
  Future<void> setConnectionStatus(
    SensorConnectionStatus status, {
    DateTime? measuredAt,
  });

  /// プリセット等のスナップショットをそのまま適用・永続化する。
  Future<void> applySnapshot(UrineSensorSnapshot snapshot);

  /// 内部 StreamController を安全に閉じる。
  Future<void> dispose();
}

/// `SharedPreferences` 永続化付きのモック尿センサーリポジトリ。
class MockUrineSensorRepository
    implements UrineSensorRepository, DemoSensorControl {
  MockUrineSensorRepository({
    required this._prefs,
    Clock? clock,
    UrineSensorSnapshot? initialSnapshot,
  })  : _clock = clock ?? systemClock,
        _current = initialSnapshot ?? const UrineSensorSnapshot.disconnected();

  final SharedPreferences _prefs;
  final Clock _clock;
  final StreamController<UrineSensorSnapshot> _controller =
      StreamController<UrineSensorSnapshot>.broadcast();

  UrineSensorSnapshot _current;
  bool _isDisposed = false;

  @override
  UrineSensorSnapshot get current => _current;

  @override
  Stream<UrineSensorSnapshot> watchLatest() => _controller.stream;

  /// 保存済みモック値を復元する。未保存または破損時は `fallbackSnapshot` を採用する。
  Future<void> initialize({required UrineSensorSnapshot fallbackSnapshot}) async {
    final raw = _prefs.getString(AnalysisThresholds.mockSensorStorageKey);
    if (raw == null || raw.isEmpty) {
      _current = fallbackSnapshot;
      await _persist(_current);
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        _current = fallbackSnapshot;
        return;
      }
      final statusString = decoded['status'];
      final status = switch (statusString) {
        'connected' => SensorConnectionStatus.connected,
        'disconnected' => SensorConnectionStatus.disconnected,
        _ => fallbackSnapshot.status,
      };
      final rawUrea = decoded['ureaPercent'];
      final urea = rawUrea is num && rawUrea.isFinite ? rawUrea.toDouble() : null;
      final rawPh = decoded['ph'];
      final ph = rawPh is num && rawPh.isFinite ? rawPh.toDouble() : null;
      final rawMeasured = decoded['measuredAtUtc'];
      final measuredAt = rawMeasured is String
          ? DateTime.tryParse(rawMeasured)?.toUtc()
          : null;

      _current = UrineSensorSnapshot(
        status: status,
        ureaPercent: urea,
        ph: ph,
        measuredAt: measuredAt,
      );
    } on FormatException {
      _current = fallbackSnapshot;
    }
  }

  @override
  Future<void> updateValues({
    double? ureaPercent,
    double? ph,
    DateTime? measuredAt,
  }) async {
    final clampedUrea = ureaPercent?.clamp(
      AnalysisThresholds.ureaDisplayMinPercent,
      AnalysisThresholds.ureaDisplayMaxPercent,
    );
    final clampedPh = ph?.clamp(
      AnalysisThresholds.phDisplayMin,
      AnalysisThresholds.phDisplayMax,
    );
    final next = _current.copyWith(
      ureaPercent: clampedUrea,
      ph: clampedPh,
      measuredAt: (measuredAt ?? _clock()).toUtc(),
    );
    await _emitAndPersist(next);
  }

  @override
  Future<void> setConnectionStatus(
    SensorConnectionStatus status, {
    DateTime? measuredAt,
  }) async {
    final next = switch (status) {
      SensorConnectionStatus.connected => _current.copyWith(
          status: SensorConnectionStatus.connected,
          ureaPercent: _current.ureaPercent ?? 2.0,
          ph: _current.ph ?? 6.4,
          measuredAt: (measuredAt ?? _clock()).toUtc(),
        ),
      _ => _current.copyWith(status: status),
    };
    await _emitAndPersist(next);
  }

  @override
  Future<void> applySnapshot(UrineSensorSnapshot snapshot) async {
    await _emitAndPersist(snapshot);
  }

  /// テスト用: Stream エラーを流してフォールバック動作を検証する。
  void emitErrorForTest(Object error, [StackTrace? stackTrace]) {
    if (!_isDisposed && !_controller.isClosed) {
      _controller.addError(error, stackTrace);
    }
  }

  Future<void> _emitAndPersist(UrineSensorSnapshot next) async {
    _current = next;
    await _persist(next);
    if (!_isDisposed && !_controller.isClosed) {
      _controller.add(next);
    }
  }

  Future<void> _persist(UrineSensorSnapshot snapshot) async {
    final payload = <String, Object?>{
      'schemaVersion': AnalysisThresholds.storageSchemaVersion,
      'status': snapshot.status == SensorConnectionStatus.connected
          ? 'connected'
          : 'disconnected',
      'ureaPercent': snapshot.ureaPercent,
      'ph': snapshot.ph,
      'measuredAtUtc': snapshot.measuredAt?.toUtc().toIso8601String(),
    };
    await _prefs.setString(
      AnalysisThresholds.mockSensorStorageKey,
      jsonEncode(payload),
    );
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _controller.close();
  }
}
