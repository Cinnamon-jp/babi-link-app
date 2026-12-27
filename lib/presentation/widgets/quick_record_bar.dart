// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';

/// 片手操作用のクイック記録バー（「おむつを替えた」「ご飯をあげた」）。
///
/// 通常画面高では下部固定、低画面高（`< 480dp`）ではスクロール領域内に配置する。
class QuickRecordBar extends StatelessWidget {
  const QuickRecordBar({
    super.key,
    required this.onRecordDiaper,
    required this.onRecordFeeding,
    required this.isDiaperBusy,
    required this.isFeedingBusy,
    required this.isPinnedBottom,
  });

  final VoidCallback onRecordDiaper;
  final VoidCallback onRecordFeeding;
  final bool isDiaperBusy;
  final bool isFeedingBusy;
  final bool isPinnedBottom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttons = LayoutBuilder(
      builder: (context, constraints) {
        final useVertical = constraints.maxWidth < 300;
        final diaperButton = FilledButton.icon(
          key: const Key('quick_record_diaper_button'),
          onPressed: isDiaperBusy ? null : onRecordDiaper,
          style: FilledButton.styleFrom(
            minimumSize: const Size(
              AnalysisThresholds.minTapTargetSize,
              AnalysisThresholds.quickRecordButtonMinHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            backgroundColor: theme.colorScheme.secondary,
            foregroundColor: theme.colorScheme.onSecondary,
          ),
          icon: const Icon(Icons.baby_changing_station_rounded, size: 20),
          label: const Text(
            'おむつを替えた',
            textAlign: TextAlign.center,
          ),
        );

        final feedingButton = FilledButton.icon(
          key: const Key('quick_record_feeding_button'),
          onPressed: isFeedingBusy ? null : onRecordFeeding,
          style: FilledButton.styleFrom(
            minimumSize: const Size(
              AnalysisThresholds.minTapTargetSize,
              AnalysisThresholds.quickRecordButtonMinHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
          ),
          icon: const Icon(Icons.restaurant_rounded, size: 20),
          label: const Text(
            'ご飯をあげた',
            textAlign: TextAlign.center,
          ),
        );

        if (useVertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              diaperButton,
              const SizedBox(height: 10),
              feedingButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: diaperButton),
            const SizedBox(width: 12),
            Expanded(child: feedingButton),
          ],
        );
      },
    );

    if (!isPinnedBottom) {
      return Padding(
        key: const Key('quick_record_bar_inline'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: buttons,
      );
    }

    return Material(
      key: const Key('quick_record_bar_pinned'),
      color: theme.colorScheme.surfaceContainerLowest,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: buttons,
          ),
        ),
      ),
    );
  }
}
