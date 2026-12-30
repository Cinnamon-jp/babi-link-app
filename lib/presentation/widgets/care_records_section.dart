// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../../domain/models/care_records.dart';

/// お世話記録セクション（v3 刷新: 2 列横並び・操作可能カード全体タップ）。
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
    final diaperElapsed =
        formatElapsedTime(careRecords.latestDiaperAtUtc, nowUtc);
    final feedingElapsed =
        formatElapsedTime(careRecords.lastFeedingAtUtc, nowUtc);
    final diaperCount24h = careRecords.diaperCountLast24Hours(nowUtc);

    final diaperCard = _CareRecordCard(
      cardKey: const Key('diaper_record_card'),
      editButtonKey: const Key('edit_diaper_button'),
      title: 'おむつ替え',
      primaryValue: diaperElapsed,
      secondaryText: '24時間で $diaperCount24h回',
      semanticsLabel:
          '前回のおむつ替え、$diaperElapsed、24時間で$diaperCount24h回。タップして編集',
      onEdit: onEditDiaper,
    );

    final feedingCard = _CareRecordCard(
      cardKey: const Key('feeding_record_card'),
      editButtonKey: const Key('edit_feeding_button'),
      title: '前回のご飯',
      primaryValue: feedingElapsed,
      secondaryText: 'タップで時刻修正',
      semanticsLabel: '前回のご飯、$feedingElapsed。タップで時刻修正',
      onEdit: onEditFeeding,
    );

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isSingleColumn = width < 360 || textScale >= 1.20;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'お世話の記録',
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        if (isSingleColumn) ...[
          diaperCard,
          const SizedBox(height: 10),
          feedingCard,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: diaperCard),
                const SizedBox(width: 10),
                Expanded(child: feedingCard),
              ],
            ),
          ),
      ],
    );
  }
}

class _CareRecordCard extends StatelessWidget {
  const _CareRecordCard({
    required this.cardKey,
    required this.editButtonKey,
    required this.title,
    required this.primaryValue,
    required this.secondaryText,
    required this.semanticsLabel,
    required this.onEdit,
  });

  final Key cardKey;
  final Key editButtonKey;
  final String title;
  final String primaryValue;
  final String secondaryText;
  final String semanticsLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;

    // InkWell の SemanticsAction.tap を消さずに単一の自然な読み上げを実現するため、
    // Semantics -> Material(cardKey) -> InkWell(editButtonKey) -> ExcludeSemantics の階層を厳守する。
    return Semantics(
      container: true,
      button: true,
      label: semanticsLabel,
      child: Material(
        key: cardKey,
        color: theme.colorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.interactiveCardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: editButtonKey,
          onTap: onEdit,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '編集',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 11.5,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        primaryValue,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          height: 1.15,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    secondaryText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
