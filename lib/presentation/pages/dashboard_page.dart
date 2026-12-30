import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../../domain/models/urine_sensor_data.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/theme_controller.dart';
import '../widgets/care_records_section.dart';
import '../widgets/cry_reason_hero_card.dart';
import '../widgets/demo_control_sheet.dart';
import '../widgets/quick_record_bar.dart';
import '../widgets/record_edit_dialog.dart';
import '../widgets/urine_sensor_section.dart';

/// BabiLink メイン 1 画面ダッシュボード（文字量削減・視覚アフォーダンス刷新 v3）。
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final DashboardController controller;
  final ThemeController themeController;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.onAppResumed());
    }
  }

  void _hideCurrentSnackBar() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  void _showMessageSnackBar(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showUndoSnackBar({
    required String label,
    required DateTime recordedAtUtc,
    required int operationToken,
  }) {
    if (!mounted) return;
    final timeText = formatAbsoluteLocalTime(
      recordedAtUtc,
      widget.controller.nowUtc,
    );
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$label（$timeText）を記録しました'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: '元に戻す',
          onPressed: () {
            unawaited(widget.controller.undoLastAction(operationToken));
          },
        ),
      ),
    );
  }

  Future<void> _handleQuickDiaper() async {
    _hideCurrentSnackBar();
    final outcome = await widget.controller.recordDiaperNow();
    if (!mounted) return;
    if (outcome.succeeded &&
        outcome.operationToken != null &&
        outcome.recordedAtUtc != null) {
      _showUndoSnackBar(
        label: 'おむつ替え',
        recordedAtUtc: outcome.recordedAtUtc!,
        operationToken: outcome.operationToken!,
      );
    }
  }

  Future<void> _handleQuickFeeding() async {
    _hideCurrentSnackBar();
    final outcome = await widget.controller.recordFeedingNow();
    if (!mounted) return;
    if (outcome.succeeded &&
        outcome.operationToken != null &&
        outcome.recordedAtUtc != null) {
      _showUndoSnackBar(
        label: 'ご飯',
        recordedAtUtc: outcome.recordedAtUtc!,
        operationToken: outcome.operationToken!,
      );
    }
  }

  Future<void> _openDiaperEditDialog() async {
    await showDiaperEditDialog(
      context: context,
      controller: widget.controller,
      onFeedback: _showMessageSnackBar,
    );
  }

  Future<void> _openFeedingEditDialog() async {
    await showFeedingEditDialog(
      context: context,
      controller: widget.controller,
      onFeedback: _showMessageSnackBar,
    );
  }

  Future<void> _openDemoSheet() async {
    await showDemoControlSheet(
      context: context,
      controller: widget.controller,
      onFeedback: _showMessageSnackBar,
    );
  }

  IconData _themeModeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  ({
    IconData icon,
    Color color,
    bool showDot,
    String tooltip,
    String snackMessage,
  }) _resolveSensorIndicator({
    required UrineSensorSnapshot snapshot,
    required DateTime nowUtc,
    required BabiLinkPalette palette,
  }) {
    final isStale = snapshot.status == SensorConnectionStatus.connected &&
        snapshot.isStale(nowUtc);
    final measured = snapshot.measuredAt;
    final timeText =
        measured != null ? formatAbsoluteLocalTime(measured, nowUtc) : null;

    return switch (snapshot.status) {
      SensorConnectionStatus.connected when isStale => (
          icon: Icons.sync_problem_rounded,
          color: palette.high.foreground,
          showDot: false,
          tooltip: 'おむつセンサー: 鮮度切れ（6時間超）',
          snackMessage: timeText == null
              ? 'おむつセンサー: 鮮度切れ（6時間超）'
              : 'おむつセンサー: 鮮度切れ（6時間超・最終計測: $timeText）',
        ),
      SensorConnectionStatus.connected => (
          icon: Icons.sensors_rounded,
          color: palette.inRange.foreground,
          showDot: true,
          tooltip: 'おむつセンサー: 接続済',
          snackMessage: timeText == null
              ? 'おむつセンサー: 接続済'
              : 'おむつセンサー: 接続済（最終計測: $timeText）',
        ),
      SensorConnectionStatus.connecting => (
          icon: Icons.sync_rounded,
          color: palette.low.foreground,
          showDot: false,
          tooltip: 'おむつセンサー: 接続中',
          snackMessage: 'おむつセンサー: 接続中',
        ),
      SensorConnectionStatus.disconnected => (
          icon: Icons.sensors_off_rounded,
          color: palette.unknown.foreground,
          showDot: false,
          tooltip: 'おむつセンサー: 未接続',
          snackMessage: 'おむつセンサー: 未接続',
        ),
      SensorConnectionStatus.error => (
          icon: Icons.portable_wifi_off_rounded,
          color: palette.high.foreground,
          showDot: false,
          tooltip: 'おむつセンサー: 読取エラー',
          snackMessage: 'おむつセンサー: 読取エラー',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompactHeight =
        screenHeight < AnalysisThresholds.compactHeightBreakpoint;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.themeController]),
      builder: (context, _) {
        final analysis = widget.controller.analysisResult;
        final careRecords = widget.controller.careRecords;
        final urineSnapshot = widget.controller.urineSnapshot;
        final nowUtc = widget.controller.nowUtc;
        final sensorMeta = _resolveSensorIndicator(
          snapshot: urineSnapshot,
          nowUtc: nowUtc,
          palette: palette,
        );

        final quickBar = QuickRecordBar(
          onRecordDiaper: _handleQuickDiaper,
          onRecordFeeding: _handleQuickFeeding,
          isDiaperBusy: widget.controller.isDiaperMutating,
          isFeedingBusy: widget.controller.isFeedingMutating,
          isPinnedBottom: !isCompactHeight,
        );

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 48,
            titleSpacing: 16,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('BabiLink'),
                  ),
                ),
                if (careRecords.isSampleData) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      key: const Key('sample_data_chip'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.sampleChipBackground,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'サンプル値',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11.5,
                          color: palette.sampleChipForeground,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                key: const Key('sensor_status_indicator'),
                tooltip: sensorMeta.tooltip,
                onPressed: () => _showMessageSnackBar(sensorMeta.snackMessage),
                icon: SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        sensorMeta.icon,
                        size: 20,
                        color: sensorMeta.color,
                      ),
                      if (sensorMeta.showDot)
                        Positioned(
                          right: 0,
                          top: 1,
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: sensorMeta.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<ThemeMode>(
                key: const Key('theme_mode_button'),
                tooltip: 'テーマ切替',
                icon: Icon(_themeModeIcon(widget.themeController.themeMode)),
                onSelected: widget.themeController.setThemeMode,
                itemBuilder: (context) => [
                  _buildThemeMenuItem(
                    mode: ThemeMode.system,
                    label: 'システム連動',
                    icon: Icons.brightness_auto_rounded,
                    selected:
                        widget.themeController.themeMode == ThemeMode.system,
                  ),
                  _buildThemeMenuItem(
                    mode: ThemeMode.light,
                    label: 'ライト',
                    icon: Icons.light_mode_rounded,
                    selected:
                        widget.themeController.themeMode == ThemeMode.light,
                  ),
                  _buildThemeMenuItem(
                    mode: ThemeMode.dark,
                    label: 'ダーク',
                    icon: Icons.dark_mode_rounded,
                    selected:
                        widget.themeController.themeMode == ThemeMode.dark,
                  ),
                ],
              ),
              if (widget.controller.canShowDemoControls)
                IconButton(
                  key: const Key('demo_controls_button'),
                  tooltip: 'デモ用パラメータ調整',
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: _openDemoSheet,
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: isCompactHeight,
            child: analysis == null
                ? const Center(child: CircularProgressIndicator())
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          isCompactHeight ? 16 : 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CryReasonHeroCard(
                              result: analysis,
                              careHint: widget.controller.currentCareHint,
                            ),
                            if (isCompactHeight) ...[
                              const SizedBox(height: 12),
                              quickBar,
                            ],
                            const SizedBox(height: 14),
                            UrineSensorSection(
                              snapshot: urineSnapshot,
                              nowUtc: nowUtc,
                            ),
                            const SizedBox(height: 14),
                            CareRecordsSection(
                              careRecords: careRecords,
                              nowUtc: nowUtc,
                              onEditDiaper: _openDiaperEditDialog,
                              onEditFeeding: _openFeedingEditDialog,
                            ),
                            const SizedBox(height: 14),
                            // 常設免責注記フッター（箱なし・最低 12sp・範囲表示も仮目安であることを明記）
                            Text(
                              '※ 推定や尿素量・pH の範囲表示は参考目安（仮分析・デモ値）であり医療診断ではありません。心配な症状がある場合は医療機関へご相談ください。',
                              key: const Key('disclaimer_footer'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12,
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          bottomNavigationBar:
              (isCompactHeight || analysis == null) ? null : quickBar,
        );
      },
    );
  }

  PopupMenuItem<ThemeMode> _buildThemeMenuItem({
    required ThemeMode mode,
    required String label,
    required IconData icon,
    required bool selected,
  }) {
    final theme = Theme.of(context);
    return PopupMenuItem<ThemeMode>(
      value: mode,
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (selected)
            Icon(
              Icons.check_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
        ],
      ),
    );
  }
}
