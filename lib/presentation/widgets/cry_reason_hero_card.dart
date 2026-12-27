// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/cry_analysis.dart';

/// 画面内で最も大きく強調表示する「泣いている理由の可能性」ヒーローカード。
class CryReasonHeroCard extends StatelessWidget {
  const CryReasonHeroCard({
    super.key,
    required this.result,
  });

  final CryAnalysisResult result;

  static IconData iconForReason(CryReason reason) => switch (reason) {
        CryReason.hungry => Icons.restaurant_rounded,
        CryReason.diaper => Icons.baby_changing_station_rounded,
        CryReason.health => Icons.favorite_outline_rounded,
        CryReason.sleepyOrComfort => Icons.bedtime_rounded,
      };

  static ReasonColorPair colorsForReason(
    BuildContext context,
    CryReason reason,
  ) {
    final palette = context.babiPalette;
    return switch (reason) {
      CryReason.hungry => palette.hungry,
      CryReason.diaper => palette.diaper,
      CryReason.health => palette.health,
      CryReason.sleepyOrComfort => palette.sleepyOrComfort,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final top = result.topReason;
    final topColors = colorsForReason(context, top.reason);
    final hasLimitedData = result.confidence == AnalysisConfidence.limitedData;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.insights_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '泣いている理由の可能性',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            if (hasLimitedData) ...[
              const SizedBox(height: 12),
              Semantics(
                label: '記録・データが不足しているため参考表示です',
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.warningBannerBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: palette.warningBannerForeground,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '記録・データが不足しているため参考表示です'
                          '${result.missingInputs.isEmpty ? '' : '（未取得: ${result.missingInputs.join('・')}）'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.warningBannerForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // 最有力 1 位のヒーロー強調領域
            Semantics(
              label:
                  '最も可能性が高い理由: ${top.reason.title} ${top.percentage}パーセント',
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: topColors.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: topColors.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLowest
                                .withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                iconForReason(top.reason),
                                size: 16,
                                color: topColors.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '最有力候補',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: topColors.onBackground,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${top.percentage}%',
                          key: const Key('hero_top_percentage'),
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: topColors.onBackground,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      top.reason.title,
                      key: const Key('hero_top_reason_title'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: topColors.onBackground,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      top.reason.careHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: topColors.onBackground,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'すべての候補（参考確率）',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < result.probabilities.length; i++) ...[
              _ProbabilityRow(
                entry: result.probabilities[i],
                isTop: i == 0,
              ),
              if (i < result.probabilities.length - 1)
                const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProbabilityRow extends StatelessWidget {
  const _ProbabilityRow({
    required this.entry,
    required this.isTop,
  });

  final CryReasonProbability entry;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final colors = CryReasonHeroCard.colorsForReason(context, entry.reason);
    final ratio = (entry.percentage / 100.0).clamp(0.0, 1.0);

    return Semantics(
      label: '${entry.reason.title}: ${entry.percentage}パーセント',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CryReasonHeroCard.iconForReason(entry.reason),
                size: 18,
                color: colors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.reason.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: isTop ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${entry.percentage}%',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                value: ratio,
                backgroundColor: palette.barBackground,
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
