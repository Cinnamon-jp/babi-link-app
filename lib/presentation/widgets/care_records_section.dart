// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../../domain/models/care_records.dart';

/// お世話記録セクション（おむつ替え経過時間＋24時間回数、前回のご飯経過時間）。
///
/// メインカードでは経過時間のみを表示する（絶対ローカル時刻は編集ダイアログ・SnackBar で表示）。
class CareRecordsSection extends StatelessWidget {
  const CareRecordsSection({
    super.key,
    required this.careRecords,
    required this.nowUtc,
    required this.onEditDiaper,
    required this.onEditFeeding,
  });

  final CareRecords careRecords;
  final DateTime nowUtc;
  final VoidCallback onEditDiaper;
  final VoidCallback onEditFeeding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final diaperElapsed =
        formatElapsedTime(careRecords.latestDiaperAtUtc, nowUtc);
    final feedingElapsed =
        formatElapsedTime(careRecords.lastFeedingAtUtc, nowUtc);
    final diaperCount24h = careRecords.diaperCountLast24Hours(nowUtc);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'お世話の記録',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        _CareRecordCard(
          cardKey: const Key('diaper_record_card'),
          editButtonKey: const Key('edit_diaper_button'),
          icon: Icons.baby_changing_station_rounded,
          iconColors: palette.diaper,
          title: '前回のおむつ替え',
          primaryValue: diaperElapsed,
          secondaryText: '$diaperCount24h回 / 直近24時間',
          editTooltip: 'おむつ替えの記録を編集',
          onEdit: onEditDiaper,
        ),
        const SizedBox(height: 12),
        _CareRecordCard(
          cardKey: const Key('feeding_record_card'),
          editButtonKey: const Key('edit_feeding_button'),
          icon: Icons.restaurant_rounded,
          iconColors: palette.hungry,
          title: '前回のご飯',
          primaryValue: feedingElapsed,
          secondaryText: '前回からの経過時間',
          editTooltip: 'ご飯の記録を編集',
          onEdit: onEditFeeding,
        ),
      ],
    );
  }
}

class _CareRecordCard extends StatelessWidget {
  const _CareRecordCard({
    required this.cardKey,
    required this.editButtonKey,
    required this.icon,
    required this.iconColors,
    required this.title,
    required this.primaryValue,
    required this.secondaryText,
    required this.editTooltip,
    required this.onEdit,
  });

  final Key cardKey;
  final Key editButtonKey;
  final IconData icon;
  final ReasonColorPair iconColors;
  final String title;
  final String primaryValue;
  final String secondaryText;
  final String editTooltip;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      key: cardKey,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        icon,
                        size: 22,
                        color: iconColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                Tooltip(
                  message: editTooltip,
                  child: OutlinedButton.icon(
                    key: editButtonKey,
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      foregroundColor: theme.colorScheme.onSurface,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('編集'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              primaryValue,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              secondaryText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
