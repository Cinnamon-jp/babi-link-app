// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/cry_analysis.dart';

/// 画面内で最も大きく強調表示する「泣いている理由の可能性」ヒーローパネル（v3 刷新）。
///
/// - Card-in-Card および 1 位の重複表示を廃止し、1 枚のソフトパステル面で構成する。
/// - 区切り線の下に残り 3 候補をコンパクトな 1 行細バー（大フォント時は 2 段）で表示する。
class CryReasonHeroCard extends StatelessWidget {
  const CryReasonHeroCard({
    super.key,
    required this.result,
    this.careHint,
  });

  final CryAnalysisResult result;

  /// 表示するケアヒント（未指定時はカテゴリの先頭バリエーションを使用）。
  final String? careHint;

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
    final others = result.probabilities.skip(1).toList(growable: false);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isLargeText = textScale >= 1.35;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: topColors.background,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: topColors.accent.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '泣いている理由の可能性',
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: topColors.onBackground,
            ),
          ),
          if (hasLimitedData) ...[
            const SizedBox(height: 8),
            Semantics(
              label: '記録・データが不足しているため参考表示です',
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: palette.warningBannerBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.warningBannerBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: palette.warningBannerForeground,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '記録・データが不足しているため参考表示です'
                        '${result.missingInputs.isEmpty ? '' : '（未取得: ${result.missingInputs.join('・')}）'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          height: 1.3,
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
          const SizedBox(height: 8),
          // 最有力 1 位の主役行（Row で確実に両端揃え）
          Semantics(
            label:
                '最も可能性が高い理由: ${top.reason.title} ${top.percentage}パーセント',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        iconForReason(top.reason),
                        size: 22,
                        color: topColors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          top.reason.title,
                          key: const Key('hero_top_reason_title'),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 21,
                            color: topColors.onBackground,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${top.percentage}%',
                  key: const Key('hero_top_percentage'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 34,
                    color: topColors.onBackground,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            careHint ?? top.reason.careHint,
            key: const Key('hero_care_hint'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              color: topColors.onBackground,
              height: 1.35,
            ),
          ),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(
              height: 1,
              thickness: 1,
              color: topColors.onBackground.withValues(alpha: 0.14),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < others.length; i++) ...[
              _CompactProbabilityRow(
                entry: others[i],
                heroOnBackground: topColors.onBackground,
                isLargeText: isLargeText,
              ),
              if (i < others.length - 1) const SizedBox(height: 6),
            ],
          ],
        ],
      ),
    );
  }
}

class _CompactProbabilityRow extends StatelessWidget {
  const _CompactProbabilityRow({
    required this.entry,
    required this.heroOnBackground,
    required this.isLargeText,
  });

  final CryReasonProbability entry;
  final Color heroOnBackground;
  final bool isLargeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = CryReasonHeroCard.colorsForReason(context, entry.reason);
    final ratio = (entry.percentage / 100.0).clamp(0.0, 1.0);
    final trackColor = heroOnBackground.withValues(alpha: 0.12);

    final progressBar = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        width: double.infinity,
        child: LinearProgressIndicator(
          value: ratio,
          backgroundColor: trackColor,
          valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
        ),
      ),
    );

    final percentText = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 34),
      child: Text(
        '${entry.percentage}%',
        textAlign: TextAlign.right,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: 12,
          color: heroOnBackground,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    if (isLargeText) {
      return Semantics(
        label: '${entry.reason.title}: ${entry.percentage}パーセント',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  CryReasonHeroCard.iconForReason(entry.reason),
                  size: 16,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    entry.reason.shortLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      color: heroOnBackground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                percentText,
              ],
            ),
            const SizedBox(height: 4),
            progressBar,
          ],
        ),
      );
    }

    return Semantics(
      label: '${entry.reason.title}: ${entry.percentage}パーセント',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            CryReasonHeroCard.iconForReason(entry.reason),
            size: 15,
            color: colors.accent,
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 4,
            child: Text(
              entry.reason.shortLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: heroOnBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: progressBar,
          ),
          const SizedBox(width: 8),
          percentText,
        ],
      ),
    );
  }
}
