import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// `SharedPreferences` を用いたアプリ設定永続化実装（テーマモード 3 択）。
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository({required this._prefs});

  final SharedPreferences _prefs;

  @override
  Future<AppSettings> load() async {
    final raw = _prefs.getString(AnalysisThresholds.settingsStorageKey);
    if (raw == null || raw.isEmpty) {
      return const AppSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return const AppSettings();
      }
      final mode = switch (decoded['themeMode']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.system,
      };
      return AppSettings(themeMode: mode);
    } on FormatException {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final modeString = switch (settings.themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    final payload = <String, Object?>{
      'schemaVersion': AnalysisThresholds.storageSchemaVersion,
      'themeMode': modeString,
    };
    await _prefs.setString(
      AnalysisThresholds.settingsStorageKey,
      jsonEncode(payload),
    );
  }
}
