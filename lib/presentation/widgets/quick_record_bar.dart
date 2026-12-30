// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';

/// 片手操作用のクイック記録バー（v3 刷新: 専用 CTA トークン・1.5dp 枠線・アイコン維持）。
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

  static const double _ctaMinHeight = 50.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final buttons = LayoutBuilder(
      builder: (context, constraints) {
        final useVertical = constraints.maxWidth < 300 || textScale >= 1.7;

        final diaperButton = _buildActionButton(
          key: const Key('quick_record_diaper_button'),
          colors: palette.quickDiaper,
          icon: Icons.baby_changing_station_rounded,
          label: 'おむつを替えた',
          onPressed: isDiaperBusy ? null : onRecordDiaper,
        );

        final feedingButton = _buildActionButton(
          key: const Key('quick_record_feeding_button'),
          colors: palette.quickFeeding,
          icon: Icons.restaurant_rounded,
          label: 'ご飯をあげた',
          onPressed: isFeedingBusy ? null : onRecordFeeding,
        );

        if (useVertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              diaperButton,
              const SizedBox(height: 8),
              feedingButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: diaperButton),
            const SizedBox(width: 10),
            Expanded(child: feedingButton),
          ],
        );
      },
    );

    if (!isPinnedBottom) {
      return Padding(
        key: const Key('quick_record_bar_inline'),
        padding: const EdgeInsets.symmetric(vertical: 4),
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
            top: BorderSide(color: palette.readOnlyCardBorder),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: buttons,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required Key key,
    required QuickActionColors colors,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return FilledButton.icon(
      key: key,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          AnalysisThresholds.minTapTargetSize,
          _ctaMinHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        backgroundColor: colors.background,
        foregroundColor: colors.foreground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colors.border,
            width: 1.5,
          ),
        ),
      ),
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
