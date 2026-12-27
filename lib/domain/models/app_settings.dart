// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// アプリ全体の設定モデル（テーマモード 3 択）。
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
  });

  final ThemeMode themeMode;

  AppSettings copyWith({ThemeMode? themeMode}) {
    return AppSettings(themeMode: themeMode ?? this.themeMode);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings && other.themeMode == themeMode;
  }

  @override
  int get hashCode => themeMode.hashCode;
}
