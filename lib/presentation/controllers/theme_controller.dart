// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// テーマモード（システム連動 / ライト / ダーク の 3 択）を管理するコントローラー。
class ThemeController extends ChangeNotifier {
  ThemeController({required this._settingsRepository});

  final SettingsRepository _settingsRepository;

  AppSettings _settings = const AppSettings();
  bool _isDisposed = false;

  ThemeMode get themeMode => _settings.themeMode;

  Future<void> initialize() async {
    final loaded = await _settingsRepository.load();
    if (_isDisposed) return;
    _settings = loaded;
    _safeNotify();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_settings.themeMode == mode) return;
    _settings = _settings.copyWith(themeMode: mode);
    _safeNotify();
    await _settingsRepository.save(_settings);
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
