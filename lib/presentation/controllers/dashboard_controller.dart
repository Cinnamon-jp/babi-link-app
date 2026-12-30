import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/utils/clock.dart';
import '../../data/demo/demo_preset.dart';
import '../../data/repositories/mock_urine_sensor_repository.dart';
import '../../domain/models/care_records.dart';
import '../../domain/models/cry_analysis.dart';
import '../../domain/models/urine_sensor_data.dart';
import '../../domain/repositories/care_record_repository.dart';
import '../../domain/repositories/urine_sensor_repository.dart';
import '../../domain/services/cry_reason_analyzer.dart';

/// クイック記録の結果。
@immutable
class QuickRecordOutcome {
  const QuickRecordOutcome({
    required this.succeeded,
    this.debounced = false,
    this.operationToken,
    this.recordedAtUtc,
  });

  final bool succeeded;
  final bool debounced;
  final int? operationToken;
  final DateTime? recordedAtUtc;
}

/// 編集操作の結果。
@immutable
class EditRecordOutcome {
  const EditRecordOutcome({
    required this.succeeded,
    this.errorMessage,
    this.latestSwapped = false,
    this.recordedAtUtc,
  });

  final bool succeeded;
  final String? errorMessage;
  final bool latestSwapped;
  final DateTime? recordedAtUtc;
}

class _UndoEntry {
  const _UndoEntry({
    required this.token,
    required this.previousRecords,
  });

  final int token;
  final CareRecords previousRecords;
}

/// メインダッシュボードの状態管理コントローラー。
///
/// ライフサイクル・堅牢性ガード:
/// - `initialize()` で永続データ復元・初回分析完了・Stream 購読・分境界タイマー起動を完結する。
/// - `watchLatest()` の `onError` で `SensorConnectionStatus.error` へ安全フォールバックする。
/// - リクエスト世代番号（`_analysisGeneration`）により古い非同期推論結果を破棄する。
/// - `analysisDebounce` フックで将来の外部 API / TFLite 推論デバウンスに対応する。
/// - `dispose()` で Stream 購読・タイマーを確実に解除し、破棄後の `notifyListeners()` を防止する。
class DashboardController extends ChangeNotifier {
  DashboardController({
    required this._urineSensorRepository,
    required this._careRecordRepository,
    required this._analyzer,
    this._demoSensorControl,
    Clock? clock,
    Random? random,
    this.enableDemoControls = true,
    this.analysisDebounce = Duration.zero,
  })  : _clock = clock ?? systemClock,
        _random = random ?? Random();

  final UrineSensorRepository _urineSensorRepository;
  final CareRecordRepository _careRecordRepository;
  final CryReasonAnalyzer _analyzer;
  final DemoSensorControl? _demoSensorControl;
  final Clock _clock;
  final Random _random;

  final bool enableDemoControls;
  final Duration analysisDebounce;

  StreamSubscription<UrineSensorSnapshot>? _sensorSubscription;
  Timer? _refreshTimer;
  Timer? _analysisDebounceTimer;

  CareRecords _careRecords = const CareRecords.emptyRecovered();
  UrineSensorSnapshot _urineSnapshot = const UrineSensorSnapshot.disconnected();
  CryAnalysisResult? _analysisResult;
  DateTime _nowUtc = DateTime.now().toUtc();
  String? _currentCareHint;
  CryReason? _lastHintReason;
  int? _lastHintIndex;

  bool _isInitialized = false;
  bool _isDisposed = false;
  bool _isApplyingPreset = false;
  bool _isDiaperMutating = false;
  bool _isFeedingMutating = false;
  int _analysisGeneration = 0;
  int _operationSequence = 0;
  int _mutationVersion = 0;

  DateTime? _lastDiaperQuickRecordAtUtc;
  DateTime? _lastFeedingQuickRecordAtUtc;
  _UndoEntry? _pendingUndo;

  CareRecords get careRecords => _careRecords;
  UrineSensorSnapshot get urineSnapshot => _urineSnapshot;
  CryAnalysisResult? get analysisResult => _analysisResult;
  String? get currentCareHint => _currentCareHint;
  DateTime get nowUtc => _nowUtc;
  bool get isInitialized => _isInitialized;
  bool get isDiaperMutating => _isDiaperMutating;
  bool get isFeedingMutating => _isFeedingMutating;
  int get mutationVersion => _mutationVersion;
  bool get canShowDemoControls =>
      enableDemoControls && _demoSensorControl != null;

  int get diaperCountLast24Hours =>
      _careRecords.diaperCountLast24Hours(_nowUtc);

  /// 初期化: レコード復元（未保存なら初回シード投入）→ 初回分析完了 → Stream 購読 → タイマー起動。
  Future<void> initialize() async {
    _nowUtc = _clock().toUtc();
    final loaded = await _careRecordRepository.load();
    if (_isDisposed) return;

    if (loaded == null) {
      final seed = buildInitialSeed(nowUtc: _nowUtc);
      _careRecords = seed.careRecords;
      await _careRecordRepository.save(_careRecords);
    } else {
      _careRecords = loaded.normalize(_nowUtc);
    }
    if (_isDisposed) return;

    _urineSnapshot = _urineSensorRepository.current;
    await _runAnalysisNow();
    if (_isDisposed) return;

    _sensorSubscription = _urineSensorRepository.watchLatest().listen(
      (snapshot) {
        if (_isDisposed || _isApplyingPreset) return;
        _urineSnapshot = snapshot;
        _nowUtc = _clock().toUtc();
        _scheduleAnalysis();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_isDisposed || _isApplyingPreset) return;
        _urineSnapshot = const UrineSensorSnapshot.error();
        _nowUtc = _clock().toUtc();
        _scheduleAnalysis();
      },
    );

    _isInitialized = true;
    _scheduleNextMinuteTick();
    _safeNotify();
  }

  /// アプリ復帰時（`AppLifecycleState.resumed`）に即時再計算とタイマー再同期を行う。
  Future<void> onAppResumed() async {
    if (_isDisposed) return;
    _nowUtc = _clock().toUtc();
    _careRecords = _careRecords.normalize(_nowUtc);
    _scheduleNextMinuteTick();
    await _runAnalysisNow();
  }

  /// ワンタップでおむつ替えを記録する（カテゴリ別 2 秒デバウンス＋処理中ロック）。
  Future<QuickRecordOutcome> recordDiaperNow() async {
    if (_isDisposed || _isDiaperMutating) {
      return const QuickRecordOutcome(succeeded: false, debounced: true);
    }
    final now = _clock().toUtc();
    final last = _lastDiaperQuickRecordAtUtc;
    if (last != null &&
        now.difference(last) < AnalysisThresholds.quickRecordDebounce) {
      return const QuickRecordOutcome(succeeded: false, debounced: true);
    }

    _isDiaperMutating = true;
    _safeNotify();
    try {
      final previous = _careRecords;
      final token = _beginMutation(keepUndo: false);
      _lastDiaperQuickRecordAtUtc = now;
      _nowUtc = now;
      _careRecords = _careRecords.recordDiaper(now, nowUtc: now);
      _pendingUndo = _UndoEntry(token: token, previousRecords: previous);

      await _careRecordRepository.save(_careRecords);
      await _runAnalysisNow();
      return QuickRecordOutcome(
        succeeded: true,
        operationToken: token,
        recordedAtUtc: now,
      );
    } finally {
      _isDiaperMutating = false;
      _safeNotify();
    }
  }

  /// ワンタップでご飯を記録する（カテゴリ別 2 秒デバウンス＋処理中ロック）。
  Future<QuickRecordOutcome> recordFeedingNow() async {
    if (_isDisposed || _isFeedingMutating) {
      return const QuickRecordOutcome(succeeded: false, debounced: true);
    }
    final now = _clock().toUtc();
    final last = _lastFeedingQuickRecordAtUtc;
    if (last != null &&
        now.difference(last) < AnalysisThresholds.quickRecordDebounce) {
      return const QuickRecordOutcome(succeeded: false, debounced: true);
    }

    _isFeedingMutating = true;
    _safeNotify();
    try {
      final previous = _careRecords;
      final token = _beginMutation(keepUndo: false);
      _lastFeedingQuickRecordAtUtc = now;
      _nowUtc = now;
      _careRecords = _careRecords.recordFeeding(now);
      _pendingUndo = _UndoEntry(token: token, previousRecords: previous);

      await _careRecordRepository.save(_careRecords);
      await _runAnalysisNow();
      return QuickRecordOutcome(
        succeeded: true,
        operationToken: token,
        recordedAtUtc: now,
      );
    } finally {
      _isFeedingMutating = false;
      _safeNotify();
    }
  }

  /// 指定された `operationToken` が現在有効な直近操作であれば取り消す。
  Future<bool> undoLastAction(int token) async {
    if (_isDisposed) return false;
    final entry = _pendingUndo;
    if (entry == null || entry.token != token) {
      return false;
    }
    _pendingUndo = null;
    _mutationVersion++;
    _nowUtc = _clock().toUtc();
    _careRecords = entry.previousRecords.normalize(_nowUtc);
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
    return true;
  }

  /// 最新のおむつ替え時刻を修正する（過去 48 時間以内〜現在時刻のみ許可）。
  Future<EditRecordOutcome> editLatestDiaper(DateTime selectedLocalOrUtc) async {
    if (_isDisposed) {
      return const EditRecordOutcome(succeeded: false);
    }
    final now = _clock().toUtc();
    final targetUtc = selectedLocalOrUtc.toUtc();
    if (targetUtc.isAfter(now)) {
      return const EditRecordOutcome(
        succeeded: false,
        errorMessage: '未来の時刻は指定できません。',
      );
    }
    if (now.difference(targetUtc) > AnalysisThresholds.diaperRetentionWindow) {
      return const EditRecordOutcome(
        succeeded: false,
        errorMessage: 'おむつ時刻は過去48時間以内のみ指定できます。',
      );
    }

    _beginMutation(keepUndo: false);
    _nowUtc = now;
    final result = _careRecords.editLatestDiaper(targetUtc, nowUtc: now);
    _careRecords = result.records;
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
    return EditRecordOutcome(
      succeeded: true,
      latestSwapped: result.latestSwapped,
      recordedAtUtc: targetUtc,
    );
  }

  /// 直近 1 件のおむつ記録を取り消す。
  Future<void> removeLatestDiaper() async {
    if (_isDisposed || _careRecords.diaperTimestampsUtc.isEmpty) return;
    _beginMutation(keepUndo: false);
    _nowUtc = _clock().toUtc();
    _careRecords = _careRecords.removeLatestDiaper(nowUtc: _nowUtc);
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
  }

  /// おむつ記録をすべてリセットする。
  Future<void> resetAllDiapers() async {
    if (_isDisposed) return;
    _beginMutation(keepUndo: false);
    _nowUtc = _clock().toUtc();
    _careRecords = _careRecords.resetDiapers();
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
  }

  /// 前回のご飯時刻を修正する（未来時刻禁止）。
  Future<EditRecordOutcome> editLastFeeding(DateTime selectedLocalOrUtc) async {
    if (_isDisposed) {
      return const EditRecordOutcome(succeeded: false);
    }
    final now = _clock().toUtc();
    final targetUtc = selectedLocalOrUtc.toUtc();
    if (targetUtc.isAfter(now)) {
      return const EditRecordOutcome(
        succeeded: false,
        errorMessage: '未来の時刻は指定できません。',
      );
    }

    _beginMutation(keepUndo: false);
    _nowUtc = now;
    _careRecords = _careRecords.recordFeeding(targetUtc);
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
    return EditRecordOutcome(succeeded: true, recordedAtUtc: targetUtc);
  }

  /// 前回のご飯記録をリセットする。
  Future<void> resetFeeding() async {
    if (_isDisposed) return;
    _beginMutation(keepUndo: false);
    _nowUtc = _clock().toUtc();
    _careRecords = _careRecords.resetFeeding();
    await _careRecordRepository.save(_careRecords);
    await _runAnalysisNow();
  }

  /// デモプリセットを適用し、お世話記録・モック尿センサーの両方を永続上書きする。
  Future<void> applyDemoPreset(DemoPresetType preset) async {
    final demo = _demoSensorControl;
    if (_isDisposed || !enableDemoControls || demo == null) return;

    _analysisDebounceTimer?.cancel();
    _beginMutation(keepUndo: false);
    _nowUtc = _clock().toUtc();
    final bundle = buildDemoPreset(preset, nowUtc: _nowUtc);
    _careRecords = bundle.careRecords;
    _urineSnapshot = bundle.urineSnapshot;
    _isApplyingPreset = true;
    try {
      await _careRecordRepository.save(_careRecords);
      await demo.applySnapshot(bundle.urineSnapshot);
      // broadcast StreamController の非同期配送による重複再計算を確実に吸収する。
      await Future<void>.microtask(() {});
    } finally {
      _isApplyingPreset = false;
    }
    if (_isDisposed) return;
    await _runAnalysisNow(forceReselectHint: true);
  }

  /// デモシートから尿素量・pH を変更する（`measuredAtUtc` を現在時刻へ更新）。
  Future<void> updateDemoUrineValues({
    double? ureaPercent,
    double? ph,
  }) async {
    final demo = _demoSensorControl;
    if (_isDisposed || !enableDemoControls || demo == null) return;
    final now = _clock().toUtc();
    _nowUtc = now;
    await demo.updateValues(
      ureaPercent: ureaPercent,
      ph: ph,
      measuredAt: now,
    );
  }

  /// デモシートからセンサー接続状態を切り替える。
  Future<void> setDemoConnectionStatus(SensorConnectionStatus status) async {
    final demo = _demoSensorControl;
    if (_isDisposed || !enableDemoControls || demo == null) return;
    final now = _clock().toUtc();
    _nowUtc = now;
    await demo.setConnectionStatus(status, measuredAt: now);
  }

  int _beginMutation({required bool keepUndo}) {
    _mutationVersion++;
    final token = ++_operationSequence;
    if (!keepUndo) {
      _pendingUndo = null;
    }
    return token;
  }

  void _scheduleAnalysis() {
    if (_isDisposed) return;
    if (analysisDebounce > Duration.zero) {
      _analysisDebounceTimer?.cancel();
      _analysisDebounceTimer = Timer(analysisDebounce, () {
        unawaited(_runAnalysisNow());
      });
      return;
    }
    unawaited(_runAnalysisNow());
  }

  Future<void> _runAnalysisNow({bool forceReselectHint = false}) async {
    if (_isDisposed) return;
    final generation = ++_analysisGeneration;
    final input = CryAnalysisInput(
      urineSensor: _urineSnapshot,
      careRecords: _careRecords,
      now: _nowUtc,
    );
    final result = await _analyzer.analyze(input);
    if (_isDisposed || generation != _analysisGeneration) {
      return;
    }
    _analysisResult = result;
    _selectCareHint(
      result.topReason.reason,
      forceReselect: forceReselectHint,
    );
    _safeNotify();
  }

  void _selectCareHint(CryReason reason, {required bool forceReselect}) {
    final hints = reason.careHints;
    if (hints.isEmpty) {
      _lastHintReason = reason;
      _lastHintIndex = null;
      _currentCareHint = null;
      return;
    }
    if (_lastHintReason == reason && !forceReselect && _currentCareHint != null) {
      return;
    }

    final int nextIndex;
    if (_lastHintReason == reason &&
        forceReselect &&
        _lastHintIndex != null &&
        hints.length > 1) {
      nextIndex = (_lastHintIndex! + 1 + _random.nextInt(hints.length - 1)) %
          hints.length;
    } else {
      nextIndex = _random.nextInt(hints.length);
    }

    _lastHintReason = reason;
    _lastHintIndex = nextIndex;
    _currentCareHint = hints[nextIndex];
  }

  void _scheduleNextMinuteTick() {
    _refreshTimer?.cancel();
    if (_isDisposed) return;
    final now = _clock();
    final secondsToNextMinute = 60 - now.second;
    final initialDelay = Duration(
      seconds: secondsToNextMinute <= 0 ? 60 : secondsToNextMinute,
    );
    _refreshTimer = Timer(initialDelay, () {
      if (_isDisposed) return;
      _nowUtc = _clock().toUtc();
      _careRecords = _careRecords.normalize(_nowUtc);
      unawaited(_runAnalysisNow());
      _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (_isDisposed) return;
        _nowUtc = _clock().toUtc();
        _careRecords = _careRecords.normalize(_nowUtc);
        unawaited(_runAnalysisNow());
      });
    });
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sensorSubscription?.cancel();
    _refreshTimer?.cancel();
    _analysisDebounceTimer?.cancel();
    super.dispose();
  }
}
