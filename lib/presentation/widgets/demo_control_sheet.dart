// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../data/demo/demo_preset.dart';
import '../../domain/models/urine_sensor_data.dart';
import '../controllers/dashboard_controller.dart';

/// デモ用パラメータ調整ボトムシート。
///
/// - プリセットシナリオ 4 種（適用前に上書き確認ダイアログ表示）
/// - センサー接続状態切替トグル（接続済 / 未接続）
/// - 尿素量（%）および尿 pH のスライダー調整
Future<void> showDemoControlSheet({
  required BuildContext context,
  required DashboardController controller,
  required void Function(String message) onFeedback,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _DemoControlSheet(
      controller: controller,
      onFeedback: onFeedback,
    ),
  );
}

class _DemoControlSheet extends StatelessWidget {
  const _DemoControlSheet({
    required this.controller,
    required this.onFeedback,
  });

  final DashboardController controller;
  final void Function(String message) onFeedback;

  Future<void> _confirmAndApplyPreset(
    BuildContext context,
    DemoPresetType preset,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) => AlertDialog(
        title: const Text('プリセットを適用しますか？'),
        content: Text(
          '現在の記録データがプリセット内容（「${preset.label}」）で上書きされます。よろしいですか？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: const Key('confirm_apply_preset_button'),
            onPressed: () => Navigator.of(confirmContext).pop(true),
            child: const Text('上書きして適用'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.applyDemoPreset(preset);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    onFeedback('デモプリセット「${preset.label}」を適用しました');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final snapshot = controller.urineSnapshot;
          final isConnected =
              snapshot.status == SensorConnectionStatus.connected;
          final ureaValue = (snapshot.ureaPercent ?? 2.0).clamp(
            AnalysisThresholds.ureaDisplayMinPercent,
            AnalysisThresholds.ureaDisplayMaxPercent,
          );
          final phValue = (snapshot.ph ?? 6.4).clamp(
            AnalysisThresholds.phDisplayMin,
            AnalysisThresholds.phDisplayMax,
          );

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (context, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(
                    'デモ用パラメータ調整',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '動作確認用の仮データ・センサー値を調整できます。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'プリセットシナリオ',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in DemoPresetType.values)
                        OutlinedButton(
                          key: Key('preset_${preset.name}'),
                          onPressed: () =>
                              _confirmAndApplyPreset(context, preset),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          child: Text(preset.label),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    key: const Key('demo_sensor_connection_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('尿センサー接続状態'),
                    subtitle: Text(isConnected ? '接続済' : '未接続（-- 表示）'),
                    value: isConnected,
                    onChanged: (connected) {
                      controller.setDemoConnectionStatus(
                        connected
                            ? SensorConnectionStatus.connected
                            : SensorConnectionStatus.disconnected,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '尿の尿素量（仮）',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${ureaValue.toStringAsFixed(1)}%',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    key: const Key('demo_urea_slider'),
                    value: ureaValue,
                    min: AnalysisThresholds.ureaDisplayMinPercent,
                    max: AnalysisThresholds.ureaDisplayMaxPercent,
                    divisions: 50,
                    label: '${ureaValue.toStringAsFixed(1)}%',
                    onChanged: isConnected
                        ? (value) {
                            final rounded =
                                (value * 10).roundToDouble() / 10.0;
                            controller.updateDemoUrineValues(
                              ureaPercent: rounded,
                            );
                          }
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '尿の pH',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        phValue.toStringAsFixed(1),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    key: const Key('demo_ph_slider'),
                    value: phValue,
                    min: AnalysisThresholds.phDisplayMin,
                    max: AnalysisThresholds.phDisplayMax,
                    divisions: 40,
                    label: phValue.toStringAsFixed(1),
                    onChanged: isConnected
                        ? (value) {
                            final rounded =
                                (value * 10).roundToDouble() / 10.0;
                            controller.updateDemoUrineValues(ph: rounded);
                          }
                        : null,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
