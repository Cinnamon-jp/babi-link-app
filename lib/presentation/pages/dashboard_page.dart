import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/theme_controller.dart';
import '../widgets/care_records_section.dart';
import '../widgets/cry_reason_hero_card.dart';
import '../widgets/demo_control_sheet.dart';
import '../widgets/quick_record_bar.dart';
import '../widgets/record_edit_dialog.dart';
import '../widgets/urine_sensor_section.dart';

/// BabiLink メイン 1 画面ダッシュボード。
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

        final quickBar = QuickRecordBar(
          onRecordDiaper: _handleQuickDiaper,
          onRecordFeeding: _handleQuickFeeding,
          isDiaperBusy: widget.controller.isDiaperMutating,
          isFeedingBusy: widget.controller.isFeedingMutating,
          isPinnedBottom: !isCompactHeight,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('BabiLink'),
            actions: [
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
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          isCompactHeight ? 24 : 28,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (careRecords.isSampleData) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  key: const Key('sample_data_chip'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.sampleChipBackground,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.science_outlined,
                                        size: 16,
                                        color: palette.sampleChipForeground,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'サンプルデータ表示中',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: palette.sampleChipForeground,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            CryReasonHeroCard(result: analysis),
                            if (isCompactHeight) ...[
                              const SizedBox(height: 16),
                              quickBar,
                            ],
                            const SizedBox(height: 20),
                            UrineSensorSection(
                              snapshot: urineSnapshot,
                              nowUtc: nowUtc,
                            ),
                            const SizedBox(height: 20),
                            CareRecordsSection(
                              careRecords: careRecords,
                              nowUtc: nowUtc,
                              onEditDiaper: _openDiaperEditDialog,
                              onEditFeeding: _openFeedingEditDialog,
                            ),
                            const SizedBox(height: 24),
                            // 常設免責注記フッター
                            Container(
                              key: const Key('disclaimer_footer'),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '※ 本表示は参考目安（仮分析・デモ値）であり、医療判断・診断を行うものではありません。心配な症状がある場合は医療機関へご相談ください。',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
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
