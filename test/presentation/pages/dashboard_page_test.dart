import 'dart:async';
import 'dart:math';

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

class _FixedRandom implements Random {
  _FixedRandom(this._value);

  final int _value;

  @override
  bool nextBool() => _value.isEven;

  @override
  double nextDouble() => 0.0;

  @override
  int nextInt(int max) => _value % max;
}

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
  Random? random,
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
    random: random ?? Random(0),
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
      expect(find.text('サンプル値'), findsOneWidget);
      expect(find.text('泣いている理由の可能性'), findsOneWidget);
      expect(find.text('目安内'), findsNWidgets(2));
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

    for (final size in const [
      Size(412, 915),
      Size(390, 844),
    ]) {
      testWidgets(
        'fits completely in one screen with Android system bars at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          tester.view.padding = const FakeViewPadding(
            left: 0,
            top: 36,
            right: 0,
            bottom: 48,
          );
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);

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
          final scrollableState = tester.state<ScrollableState>(
            find.byType(Scrollable),
          );
          expect(
            scrollableState.position.maxScrollExtent,
            0.0,
            reason:
                'Expected maxScrollExtent == 0 at ${size.width}x${size.height} with system bars',
          );

          final barTop =
              tester.getTopLeft(find.byKey(const Key('quick_record_bar_pinned'))).dy;
          for (final keyName in const [
            'hero_top_reason_title',
            'urea_metric_card',
            'ph_metric_card',
            'diaper_record_card',
            'feeding_record_card',
            'disclaimer_footer',
          ]) {
            final rect = tester.getRect(find.byKey(Key(keyName)));
            expect(
              rect.bottom,
              lessThanOrEqualTo(barTop + 0.5),
              reason: '$keyName should fit above QuickRecordBar',
            );
          }
          expect(
            tester.getBottomLeft(find.byKey(const Key('quick_record_bar_pinned'))).dy,
            lessThanOrEqualTo(size.height + 0.5),
          );
        },
      );
    }

    for (final size in const [
      Size(360, 640),
      Size(412, 915),
    ]) {
      testWidgets(
        'worst-case long text and warning state renders without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final diaper23h59m =
              baseNow.subtract(const Duration(hours: 23, minutes: 59));
          final env = await _createControllers(
            clock: () => baseNow,
            initialPrefs: {
              'babi_link_care_records_v1':
                  '{"schemaVersion":1,"firstLaunchSeeded":true,"isSampleData":true,'
                      '"trackingStartedAtUtc":"${diaper23h59m.toIso8601String()}",'
                      '"diaperTimestampsUtc":["${diaper23h59m.toIso8601String()}"],'
                      '"lastFeedingAtUtc":null}',
              'babi_link_mock_sensor_v1':
                  '{"schemaVersion":1,"status":"connected","ureaPercent":4.2,"ph":8.2,'
                      '"measuredAtUtc":"${baseNow.toIso8601String()}"}',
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

          expect(tester.takeException(), isNull);
          expect(
            tester
                .widget<Text>(find.byKey(const Key('hero_top_reason_title')))
                .data,
            '体調・水分状態が気になる',
          );
          expect(
            find.textContaining('記録・データが不足しているため参考表示です'),
            findsOneWidget,
          );
          expect(find.text('23時間59分前'), findsOneWidget);
          expect(find.text('高め・要確認'), findsNWidgets(2));
        },
      );
    }

    for (final scale in const [1.15, 1.25]) {
      testWidgets(
        'renders without overflow at 360x640 boundary with textScale=$scale',
        (tester) async {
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
              data: MediaQueryData(
                size: const Size(360, 640),
                textScaler: TextScaler.linear(scale),
              ),
              child: BabiLinkApp(
                dashboardController: env.dashboard,
                themeController: env.theme,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          // 1.15x は 2 列横並び（同じ Y 座標）、1.25x は 1 列縦並び（下側カードの Y が大きい）
          final ureaTop =
              tester.getTopLeft(find.byKey(const Key('urea_metric_card'))).dy;
          final phTop =
              tester.getTopLeft(find.byKey(const Key('ph_metric_card'))).dy;
          if (scale < 1.20) {
            expect(ureaTop, equals(phTop));
          } else {
            expect(phTop, greaterThan(ureaTop));
          }
        },
      );
    }

    testWidgets(
      'removes redundant labels visually while retaining Semantics labels',
      (tester) async {
        final env = await _createControllers(clock: () => baseNow);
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

          expect(find.text('おむつセンサー（仮目安）'), findsNothing);
          expect(find.text('お世話の記録'), findsNothing);
          expect(find.text('編集'), findsNothing);
          expect(find.text('タップで時刻修正'), findsNothing);
          expect(find.text('目安 1.0–3.0%'), findsNothing);
          expect(find.text('目安 5.5–7.5'), findsNothing);

          expect(
            tester.getSemantics(find.byKey(const Key('urea_metric_card'))).label,
            contains('目安 1.0–3.0%'),
          );
          expect(
            tester.getSemantics(find.byKey(const Key('ph_metric_card'))).label,
            contains('目安 5.5–7.5'),
          );
          expect(
            tester.getSemantics(find.byKey(const Key('diaper_record_card'))).label,
            contains('タップして編集'),
          );
          expect(
            tester.getSemantics(find.byKey(const Key('feeding_record_card'))).label,
            contains('タップして編集'),
          );
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'AppBar sensor status button distinguishes all 5 states and shows SnackBar on tap',
      (tester) async {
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

        final indicatorFinder = find.byKey(const Key('sensor_status_indicator'));
        expect(indicatorFinder, findsOneWidget);
        expect(
          find.descendant(
            of: indicatorFinder,
            matching: find.byIcon(Icons.sensors_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(indicatorFinder);
        await tester.pumpAndSettle();
        expect(find.textContaining('おむつセンサー: 接続済'), findsOneWidget);
        expect(find.textContaining('最終計測:'), findsOneWidget);

        // Stale connected
        await env.sensor.applySnapshot(
          UrineSensorSnapshot(
            status: SensorConnectionStatus.connected,
            ureaPercent: 2.0,
            ph: 6.4,
            measuredAt: baseNow.subtract(const Duration(hours: 7)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: indicatorFinder,
            matching: find.byIcon(Icons.sync_problem_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(indicatorFinder);
        await tester.pumpAndSettle();
        expect(find.textContaining('鮮度切れ（6時間超'), findsOneWidget);

        // Connecting
        await env.sensor.applySnapshot(
          UrineSensorSnapshot(
            status: SensorConnectionStatus.connecting,
            ureaPercent: null,
            ph: null,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: indicatorFinder,
            matching: find.byIcon(Icons.sync_rounded),
          ),
          findsOneWidget,
        );

        // Disconnected
        await env.sensor.applySnapshot(
          const UrineSensorSnapshot.disconnected(),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: indicatorFinder,
            matching: find.byIcon(Icons.sensors_off_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(indicatorFinder);
        await tester.pumpAndSettle();
        expect(find.text('おむつセンサー: 未接続'), findsOneWidget);

        // Error
        env.sensor.emitErrorForTest(Exception('boom'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: indicatorFinder,
            matching: find.byIcon(Icons.portable_wifi_off_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(indicatorFinder);
        await tester.pumpAndSettle();
        expect(find.text('おむつセンサー: 読取エラー'), findsOneWidget);
      },
    );

    test(
      'all 20 care hints are unique, forbidden-word free, and health hints advise clinic consultation',
      () {
        final seen = <String>{};
        for (final reason in CryReason.values) {
          expect(reason.careHints.length, 5);
          expect(reason.careHint, reason.careHints.first);
          for (final hint in reason.careHints) {
            expect(seen.add(hint), isTrue, reason: 'Duplicate hint: $hint');
            expect(hint, isNot(contains('正常')));
            expect(hint, isNot(contains('注意')));
            expect(hint, isNot(contains('泣き声')));
            if (reason == CryReason.health) {
              expect(hint, contains('医療機関'));
            }
          }
        }
        expect(seen.length, 20);
      },
    );

    testWidgets(
      'care hint re-rolls to a different hint on same preset and stays stable on resume, theme change, and minor slider tweaks',
      (tester) async {
        final env = await _createControllers(
          clock: () => baseNow,
          random: _FixedRandom(0),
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

        final initialHint = env.dashboard.currentCareHint;
        expect(initialHint, isNotNull);

        // Same reason on app resume does not re-roll
        await env.dashboard.onAppResumed();
        await tester.pumpAndSettle();
        expect(env.dashboard.currentCareHint, initialHint);

        // Theme change does not re-roll
        await env.theme.setThemeMode(ThemeMode.dark);
        await tester.pumpAndSettle();
        expect(env.dashboard.currentCareHint, initialHint);

        // Minor slider tweak keeping same top reason does not re-roll
        await env.dashboard.updateDemoUrineValues(ureaPercent: 2.2);
        await tester.pumpAndSettle();
        expect(env.dashboard.currentCareHint, initialHint);

        // Applying same preset repeatedly MUST pick a different hint every time
        await env.dashboard.applyDemoPreset(DemoPresetType.sleepyOrComfort);
        await tester.pumpAndSettle();
        final afterFirstPreset = env.dashboard.currentCareHint;
        expect(afterFirstPreset, isNot(equals(initialHint)));

        await env.dashboard.applyDemoPreset(DemoPresetType.sleepyOrComfort);
        await tester.pumpAndSettle();
        final afterSecondPreset = env.dashboard.currentCareHint;
        expect(afterSecondPreset, isNot(equals(afterFirstPreset)));
      },
    );

    for (final size in const [
      Size(390, 844),
      Size(412, 915),
    ]) {
      testWidgets(
        'fits completely in one screen with longest 36-char hint and system bars at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          tester.view.padding = const FakeViewPadding(
            left: 0,
            top: 36,
            right: 0,
            bottom: 48,
          );
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);

          // index 3 is the longest 36-char sleepyOrComfort hint.
          final env = await _createControllers(
            clock: () => baseNow,
            random: _FixedRandom(3),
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

          expect(
            env.dashboard.currentCareHint,
            CryReason.sleepyOrComfort.careHints[3],
          );
          final maxHintLength = CryReason.values
              .expand((r) => r.careHints)
              .map((h) => h.length)
              .reduce(max);
          expect(env.dashboard.currentCareHint!.length, maxHintLength);
          expect(tester.takeException(), isNull);
          final scrollableState = tester.state<ScrollableState>(
            find.byType(Scrollable),
          );
          expect(scrollableState.position.maxScrollExtent, 0.0);
        },
      );
    }

    testWidgets(
      'renders without overflow at 320x568 with TextScaler.linear(2.0)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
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
              size: Size(320, 568),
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
      },
    );
  });
}
