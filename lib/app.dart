// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'presentation/controllers/dashboard_controller.dart';
import 'presentation/controllers/theme_controller.dart';
import 'presentation/pages/dashboard_page.dart';

/// BabiLink アプリケーションルート。
class BabiLinkApp extends StatelessWidget {
  const BabiLinkApp({
    super.key,
    required this.dashboardController,
    required this.themeController,
    this.fontFamily,
  });

  final DashboardController dashboardController;
  final ThemeController themeController;

  /// ゴールデンテスト等で日本語フォントを差し替えるための任意指定。
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'BabiLink',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ja', 'JP'),
          supportedLocales: const [Locale('ja', 'JP')],
          localizationsDelegates: const [
            // ignore: deprecated_member_use
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            // ignore: deprecated_member_use
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(fontFamily: fontFamily),
          darkTheme: AppTheme.dark(fontFamily: fontFamily),
          themeMode: themeController.themeMode,
          home: DashboardPage(
            controller: dashboardController,
            themeController: themeController,
          ),
        );
      },
    );
  }
}
