// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/utils/clock.dart';
import 'data/demo/demo_preset.dart';
import 'data/repositories/mock_urine_sensor_repository.dart';
import 'data/repositories/shared_preferences_care_record_repository.dart';
import 'data/repositories/shared_preferences_settings_repository.dart';
import 'data/services/rule_based_cry_reason_analyzer.dart';
import 'presentation/controllers/dashboard_controller.dart';
import 'presentation/controllers/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final nowUtc = systemClock().toUtc();
  final seed = buildInitialSeed(nowUtc: nowUtc);

  final settingsRepository = SharedPreferencesSettingsRepository(prefs: prefs);
  final themeController = ThemeController(
    settingsRepository: settingsRepository,
  );
  await themeController.initialize();

  final careRecordRepository = SharedPreferencesCareRecordRepository(
    prefs: prefs,
    clock: systemClock,
  );
  final mockSensorRepository = MockUrineSensorRepository(
    prefs: prefs,
    clock: systemClock,
  );
  await mockSensorRepository.initialize(fallbackSnapshot: seed.urineSnapshot);

  final dashboardController = DashboardController(
    urineSensorRepository: mockSensorRepository,
    careRecordRepository: careRecordRepository,
    analyzer: const RuleBasedCryReasonAnalyzer(),
    demoSensorControl: mockSensorRepository,
    clock: systemClock,
  );
  await dashboardController.initialize();

  runApp(
    BabiLinkApp(
      dashboardController: dashboardController,
      themeController: themeController,
    ),
  );
}
