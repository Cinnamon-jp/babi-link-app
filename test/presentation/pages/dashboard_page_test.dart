import 'dart:async';

import 'package:babi_link/app.dart';
import 'package:babi_link/data/demo/demo_preset.dart';
import 'package:babi_link/data/repositories/mock_urine_sensor_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_care_record_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_settings_repository.dart';
import 'package:babi_link/data/services/rule_based_cry_reason_analyzer.dart';
import 'package:babi_link/domain/models/cry_analysis.dart';
import 'package:babi_link/domain/models/urine_sensor_data.dart';
import 'package:babi_link/domain/services/cry_reason_analyzer.dart';
import 'package:babi_link/presentation/controllers/dashboard_controller.dart';
import 'package:babi_link/presentation/controllers/theme_controller.dart';
import 'package:babi_link/presentation/widgets/record_edit_dialog.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControlledAsyncAnalyzer implements CryReasonAnalyzer {
  final List<({Completer<CryAnalysisResult> completer, CryAnalysisInput input})>
      pending = [];

  @override
  Future<CryAnalysisResult> analyze(CryAnalysisInput input) {
    final completer = Completer<CryAnalysisResult>();
    pending.add((completer: completer, input: input));
    return completer.future;
  }
}

Future<
    ({
      DashboardController dashboard,
      ThemeController theme,
      MockUrineSensorRepository sensor,
    })> _createControllers({
  required DateTime Function() clock,
  bool enableDemoControls = true,
  CryReasonAnalyzer? analyzer,
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final seed = buildInitialSeed(nowUtc: clock().toUtc());

  final settingsRepo = SharedPreferencesSettingsRepository(prefs: prefs);
  final themeController = ThemeController(settingsRepository: settingsRepo);
  await themeController.initialize();

  final careRepo = SharedPreferencesCareRecordRepository(
    prefs: prefs,
    clock: clock,
  );
  final sensorRepo = MockUrineSensorRepository(prefs: prefs, clock: clock);
  await sensorRepo.initialize(fallbackSnapshot: seed.urineSnapshot);

  final dashboardController = DashboardController(
    urineSensorRepository: sensorRepo,
    careRecordRepository: careRepo,
    analyzer: analyzer ?? const RuleBasedCryReasonAnalyzer(),
    demoSensorControl: sensorRepo,
    clock: clock,
    enableDemoControls: enableDemoControls,
  );
  await dashboardController.initialize();

  return (
    dashboard: dashboardController,
    theme: themeController,
    sensor: sensorRepo,
  );
}

void main() {
  final baseNow = DateTime.utc(2026, 12, 27, 12, 0, 0);

  group('DashboardController lifecycle and robustness', () {
    test('falls back to SensorConnectionStatus.error on stream error without crashing', () async {
      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      env.sensor.emitErrorForTest(Exception('BLE disconnected unexpectedly'));
      await Future<void>.delayed(Duration.zero);

      expect(env.dashboard.urineSnapshot.status, SensorConnectionStatus.error);
      expect(
        env.dashboard.analysisResult!.confidence,
        AnalysisConfidence.limitedData,
      );
      expect(env.dashboard.analysisResult!.missingInputs, contains('尿データ'));
    });

    test('discards stale out-of-order async analysis results via generation counter', () async {
      final analyzer = _ControlledAsyncAnalyzer();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final seed = buildInitialSeed(nowUtc: baseNow);
      final careRepo = SharedPreferencesCareRecordRepository(
        prefs: prefs,
        clock: () => baseNow,
      );
      final sensorRepo = MockUrineSensorRepository(
        prefs: prefs,
        clock: () => baseNow,
      );
      await sensorRepo.initialize(fallbackSnapshot: seed.urineSnapshot);

      final controller = DashboardController(
        urineSensorRepository: sensorRepo,
        careRecordRepository: careRepo,
        analyzer: analyzer,
        demoSensorControl: sensorRepo,
        clock: () => baseNow,
      );

      final initFuture = controller.initialize();
      await Future<void>.delayed(Duration.zero);
      expect(analyzer.pending.length, 1);
      final firstResult = CryAnalysisResult(
        probabilities: const [
          CryReasonProbability(reason: CryReason.hungry, percentage: 100),
          CryReasonProbability(reason: CryReason.health, percentage: 0),
          CryReasonProbability(reason: CryReason.diaper, percentage: 0),
          CryReasonProbability(reason: CryReason.sleepyOrComfort, percentage: 0),
        ],
        confidence: AnalysisConfidence.normal,
      );
      analyzer.pending.first.completer.complete(firstResult);
      await initFuture;

      // Trigger two overlapping updates
      await sensorRepo.updateValues(ureaPercent: 3.5);
      await Future<void>.delayed(Duration.zero);
      await sensorRepo.updateValues(ureaPercent: 4.5);
      await Future<void>.delayed(Duration.zero);
      expect(analyzer.pending.length, 3);

      final newerResult = CryAnalysisResult(
        probabilities: const [
          CryReasonProbability(reason: CryReason.health, percentage: 100),
          CryReasonProbability(reason: CryReason.hungry, percentage: 0),
          CryReasonProbability(reason: CryReason.diaper, percentage: 0),
          CryReasonProbability(reason: CryReason.sleepyOrComfort, percentage: 0),
        ],
        confidence: AnalysisConfidence.normal,
      );
      final staleResult = CryAnalysisResult(
        probabilities: const [
          CryReasonProbability(reason: CryReason.diaper, percentage: 100),
          CryReasonProbability(reason: CryReason.health, percentage: 0),
          CryReasonProbability(reason: CryReason.hungry, percentage: 0),
          CryReasonProbability(reason: CryReason.sleepyOrComfort, percentage: 0),
        ],
        confidence: AnalysisConfidence.normal,
      );

      // Complete newer first, then stale
      analyzer.pending[2].completer.complete(newerResult);
      await Future<void>.delayed(Duration.zero);
      analyzer.pending[1].completer.complete(staleResult);
      await Future<void>.delayed(Duration.zero);

      expect(controller.analysisResult!.topReason.reason, CryReason.health);

      controller.dispose();
      // Subsequent stream events after dispose must not throw
      await sensorRepo.updateValues(ureaPercent: 2.0);
      await sensorRepo.dispose();
    });

    test('validates diaper edit range (48h..now) and clamps date picker initialDate', () async {
      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      final futureResult = await env.dashboard.editLatestDiaper(
        baseNow.add(const Duration(minutes: 1)),
      );
      expect(futureResult.succeeded, isFalse);

      final tooOldResult = await env.dashboard.editLatestDiaper(
        baseNow.subtract(const Duration(hours: 48, minutes: 1)),
      );
      expect(tooOldResult.succeeded, isFalse);

      final clamped = clampPickerInitialDate(
        candidate: DateTime(2026, 12, 10),
        firstDate: DateTime(2026, 12, 25),
        lastDate: DateTime(2026, 12, 27),
      );
      expect(clamped, DateTime(2026, 12, 25));

      final clampedFuture = clampPickerInitialDate(
        candidate: DateTime(2026, 12, 30),
        firstDate: DateTime(2026, 12, 25),
        lastDate: DateTime(2026, 12, 27),
      );
      expect(clampedFuture, DateTime(2026, 12, 27));
    });

    test('category-independent 2s debounce and tokened Undo restore feeding accurately', () async {
      var now = baseNow;
      final env = await _createControllers(clock: () => now);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      final originalFeeding = env.dashboard.careRecords.lastFeedingAtUtc;

      final firstDiaper = await env.dashboard.recordDiaperNow();
      expect(firstDiaper.succeeded, isTrue);
      // Immediate second diaper tap is debounced
      final secondDiaper = await env.dashboard.recordDiaperNow();
      expect(secondDiaper.succeeded, isFalse);
      expect(secondDiaper.debounced, isTrue);

      // Immediate feeding tap right after diaper MUST succeed
      final firstFeeding = await env.dashboard.recordFeedingNow();
      expect(firstFeeding.succeeded, isTrue);
      expect(env.dashboard.careRecords.lastFeedingAtUtc, now);

      // Previous diaper Undo token is invalidated by feeding mutation
      expect(
        await env.dashboard.undoLastAction(firstDiaper.operationToken!),
        isFalse,
      );

      // Latest feeding Undo token restores exact previous feeding timestamp
      expect(
        await env.dashboard.undoLastAction(firstFeeding.operationToken!),
        isTrue,
      );
      expect(env.dashboard.careRecords.lastFeedingAtUtc, originalFeeding);
    });
  });

  group('DashboardPage UI flows, responsive sizes, and Accessibility', () {
    testWidgets('shows initial seed, hides cry audio & diagnostic labels, handles quick record + Undo', (tester) async {
      final now = baseNow;
      final env = await _createControllers(clock: () => now);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sample_data_chip')), findsOneWidget);
      expect(find.text('サンプルデータ表示中'), findsOneWidget);
      expect(find.text('泣いている理由の可能性'), findsOneWidget);
      expect(find.text('目安範囲内'), findsNWidgets(2));
      expect(find.textContaining('正常'), findsNothing);
      expect(find.textContaining('注意'), findsNothing);
      expect(find.textContaining('泣き声'), findsNothing);

      // Tap quick record feeding -> sample chip clears & Undo SnackBar appears
      await tester.tap(find.byKey(const Key('quick_record_feeding_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sample_data_chip')), findsNothing);
      expect(find.textContaining('を記録しました'), findsOneWidget);
      expect(find.text('元に戻す'), findsOneWidget);

      await tester.tap(find.text('元に戻す'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sample_data_chip')), findsOneWidget);
    });

    testWidgets('demo sheet warns before overwrite, applies preset, and toggles disconnected', (tester) async {
      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo_controls_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preset_urineOutOfRange')));
      await tester.pumpAndSettle();

      expect(find.textContaining('上書きされます'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_apply_preset_button')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const Key('hero_top_reason_title')))
            .data,
        '体調・水分状態が気になる',
      );
      expect(find.byKey(const Key('sample_data_chip')), findsOneWidget);

      // Toggle disconnected -> -- & limitedData banner
      await tester.tap(find.byKey(const Key('demo_controls_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo_sensor_connection_switch')));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byKey(const Key('demo_urea_slider'))))
          .pop();
      await tester.pumpAndSettle();

      expect(find.text('--'), findsNWidgets(2));
      expect(
        find.textContaining('記録・データが不足しているため参考表示です'),
        findsOneWidget,
      );
    });

    testWidgets('diaper edit dialog supports removing latest entry and confirmed full reset', (tester) async {
      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      final editDiaperFinder = find.byKey(const Key('edit_diaper_button'));
      await tester.ensureVisible(editDiaperFinder);
      await tester.tap(editDiaperFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('diaper_remove_latest_button')));
      await tester.pumpAndSettle();
      expect(env.dashboard.careRecords.diaperHistoryCount, 3);

      await tester.ensureVisible(editDiaperFinder);
      await tester.tap(editDiaperFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('diaper_reset_all_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_reset_diapers_button')));
      await tester.pumpAndSettle();

      expect(env.dashboard.careRecords.diaperTimestampsUtc, isEmpty);
      expect(env.dashboard.careRecords.trackingStartedAtUtc, isNull);
    });

    testWidgets('opening diaper date picker for >48h record clamps initialDate without AssertionError', (tester) async {
      final veryOldDiaper = baseNow.subtract(const Duration(hours: 72));
      final env = await _createControllers(
        clock: () => baseNow,
        initialPrefs: {
          'babi_link_care_records_v1':
              '{"schemaVersion":1,"firstLaunchSeeded":true,"isSampleData":false,'
                  '"trackingStartedAtUtc":"${veryOldDiaper.toIso8601String()}",'
                  '"diaperTimestampsUtc":["${veryOldDiaper.toIso8601String()}"],'
                  '"lastFeedingAtUtc":"${baseNow.subtract(const Duration(hours: 1)).toIso8601String()}"}',
        },
      );
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      final editDiaperFinder = find.byKey(const Key('edit_diaper_button'));
      await tester.ensureVisible(editDiaperFinder);
      await tester.tap(editDiaperFinder);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('diaper_pick_time_button')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CalendarDatePicker), findsOneWidget);
    });

    testWidgets('AppLifecycleState.resumed recalculates elapsed times immediately', (tester) async {
      var now = baseNow;
      final env = await _createControllers(clock: () => now);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1時間30分前'), findsOneWidget);

      now = baseNow.add(const Duration(hours: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('3時間30分前'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('hero_top_reason_title')))
            .data,
        'お腹が空いた',
      );
    });

    testWidgets('feeding edit dialog displays absolute local time and confirms reset', (tester) async {
      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        BabiLinkApp(
          dashboardController: env.dashboard,
          themeController: env.theme,
        ),
      );
      await tester.pumpAndSettle();

      final editFeedingFinder = find.byKey(const Key('edit_feeding_button'));
      await tester.ensureVisible(editFeedingFinder);
      await tester.tap(editFeedingFinder);
      await tester.pumpAndSettle();

      expect(find.textContaining('前回の記録: '), findsOneWidget);
      expect(find.textContaining('今日 '), findsOneWidget);

      await tester.tap(find.byKey(const Key('feeding_reset_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_reset_feeding_button')));
      await tester.pumpAndSettle();

      expect(env.dashboard.careRecords.lastFeedingAtUtc, isNull);
    });

    for (final size in const [
      Size(320, 568),
      Size(360, 640),
      Size(412, 915),
      Size(800, 360),
    ]) {
      testWidgets('renders without overflow at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final env = await _createControllers(clock: () => baseNow);
        addTearDown(() async {
          env.dashboard.dispose();
          env.theme.dispose();
          await env.sensor.dispose();
        });

        await tester.pumpWidget(
          BabiLinkApp(
            dashboardController: env.dashboard,
            themeController: env.theme,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        if (size.height < 480) {
          expect(find.byKey(const Key('quick_record_bar_inline')), findsOneWidget);
          expect(find.byKey(const Key('quick_record_bar_pinned')), findsNothing);
        } else {
          expect(find.byKey(const Key('quick_record_bar_pinned')), findsOneWidget);
          expect(find.byKey(const Key('quick_record_bar_inline')), findsNothing);
        }
      });
    }

    testWidgets('renders without overflow under TextScaler.linear(2.0)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final env = await _createControllers(clock: () => baseNow);
      addTearDown(() async {
        env.dashboard.dispose();
        env.theme.dispose();
        await env.sensor.dispose();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(2.0),
          ),
          child: BabiLinkApp(
            dashboardController: env.dashboard,
            themeController: env.theme,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('meets tap target, label, and WCAG contrast guidelines in $mode', (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final env = await _createControllers(clock: () => baseNow);
        await env.theme.setThemeMode(mode);
        addTearDown(() async {
          env.dashboard.dispose();
          env.theme.dispose();
          await env.sensor.dispose();
        });

        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            BabiLinkApp(
              dashboardController: env.dashboard,
              themeController: env.theme,
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      });
    }
  });
}
