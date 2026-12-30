// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../../domain/models/care_records.dart';

/// お世話記録セクション（文字量削減 v3: 見出し・編集文字廃止＋カテゴリ色鉛筆バッジ）。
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
    final palette = context.babiPalette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
      badgeBackground: isDark
          ? palette.quickDiaper.background
          : palette.diaper.background,
      accentColor: palette.diaper.accent,
      semanticsLabel:
          '前回のおむつ替え、$diaperElapsed、24時間で$diaperCount24h回。タップして編集',
      onEdit: onEditDiaper,
    );

    final feedingCard = _CareRecordCard(
      cardKey: const Key('feeding_record_card'),
      editButtonKey: const Key('edit_feeding_button'),
      title: '前回のご飯',
      primaryValue: feedingElapsed,
      badgeBackground: isDark
          ? palette.quickFeeding.background
          : palette.hungry.background,
      accentColor: palette.hungry.accent,
      semanticsLabel: '前回のご飯、$feedingElapsed。タップして編集',
      onEdit: onEditFeeding,
    );

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isSingleColumn = width < 360 || textScale >= 1.20;

    if (isSingleColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          diaperCard,
          const SizedBox(height: 10),
          feedingCard,
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: diaperCard),
          const SizedBox(width: 10),
          Expanded(child: feedingCard),
        ],
      ),
    );
  }
}

class _CareRecordCard extends StatelessWidget {
  const _CareRecordCard({
    required this.cardKey,
    required this.editButtonKey,
    required this.title,
    required this.primaryValue,
    this.secondaryText,
    required this.badgeBackground,
    required this.accentColor,
    required this.semanticsLabel,
    required this.onEdit,
  });

  final Key cardKey;
  final Key editButtonKey;
  final String title;
  final String primaryValue;
  final String? secondaryText;
  final Color badgeBackground;
  final Color accentColor;
  final String semanticsLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final isDark = theme.brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(18));

    // Semantics -> DecoratedBox(角丸一致の影) -> Material(cardKey) -> InkWell(editButtonKey) -> ExcludeSemantics
    // の階層を厳守し、InkWell の SemanticsAction.tap と単一読み上げ・両 Key を両立させる。
    return Semantics(
      container: true,
      button: true,
      label: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Material(
          key: cardKey,
          color: theme.colorScheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: palette.interactiveCardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: editButtonKey,
            onTap: onEdit,
            splashColor: accentColor.withValues(alpha: 0.12),
            highlightColor: accentColor.withValues(alpha: 0.08),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.start,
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
                        const SizedBox(width: 6),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: badgeBackground,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.28),
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: accentColor,
                          ),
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
                    if (secondaryText != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        secondaryText!,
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
