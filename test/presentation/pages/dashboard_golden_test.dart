@Tags(['golden'])
@TestOn('linux')
library;

import 'dart:io';
import 'dart:math';

import 'package:babi_link/app.dart';
import 'package:babi_link/data/demo/demo_preset.dart';
import 'package:babi_link/data/repositories/mock_urine_sensor_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_care_record_repository.dart';
import 'package:babi_link/data/repositories/shared_preferences_settings_repository.dart';
import 'package:babi_link/data/services/rule_based_cry_reason_analyzer.dart';
import 'package:babi_link/presentation/controllers/dashboard_controller.dart';
import 'package:babi_link/presentation/controllers/theme_controller.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _japaneseFontFamily = 'IPAPGothic';
const _japaneseFontPath = '/usr/share/fonts/opentype/ipafont-gothic/ipagp.ttf';

Future<void> _loadGoldenFonts() async {
  final jaFile = File(_japaneseFontPath);
  if (!jaFile.existsSync()) {
    fail('Japanese TTF font not found at $_japaneseFontPath');
  }
  final jaLoader = FontLoader(_japaneseFontFamily)
    ..addFont(
      jaFile.readAsBytes().then(ByteData.sublistView),
    );
  await jaLoader.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
  final iconFontPath =
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final iconFile = File(iconFontPath);
  if (!iconFile.existsSync()) {
    fail('MaterialIcons font not found at $iconFontPath');
  }
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(
      iconFile.readAsBytes().then(ByteData.sublistView),
    );
  await iconLoader.load();
}

Future<void> _pumpGoldenApp(
  WidgetTester tester, {
  required ThemeMode themeMode,
}) async {
  final fixedNow = DateTime.utc(2026, 12, 27, 12, 0, 0);
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final seed = buildInitialSeed(nowUtc: fixedNow);

  final settingsRepo = SharedPreferencesSettingsRepository(prefs: prefs);
  final themeController = ThemeController(settingsRepository: settingsRepo);
  await themeController.initialize();
  await themeController.setThemeMode(themeMode);

  final careRepo = SharedPreferencesCareRecordRepository(
    prefs: prefs,
    clock: () => fixedNow,
  );
  final sensorRepo = MockUrineSensorRepository(
    prefs: prefs,
    clock: () => fixedNow,
  );
  await sensorRepo.initialize(fallbackSnapshot: seed.urineSnapshot);

  final dashboardController = DashboardController(
    urineSensorRepository: sensorRepo,
    careRecordRepository: careRepo,
    analyzer: const RuleBasedCryReasonAnalyzer(),
    demoSensorControl: sensorRepo,
    clock: () => fixedNow,
    random: Random(0),
  );
  await dashboardController.initialize();

  addTearDown(() async {
    dashboardController.dispose();
    themeController.dispose();
    await sensorRepo.dispose();
  });

  await tester.pumpWidget(
    BabiLinkApp(
      dashboardController: dashboardController,
      themeController: themeController,
      fontFamily: _japaneseFontFamily,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _loadGoldenFonts();
  });

  testWidgets('dashboard light theme golden', (tester) async {
    await _pumpGoldenApp(tester, themeMode: ThemeMode.light);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dashboard_light.png'),
    );
  });

  testWidgets('dashboard dark theme golden', (tester) async {
    await _pumpGoldenApp(tester, themeMode: ThemeMode.dark);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dashboard_dark.png'),
    );
  });
}
