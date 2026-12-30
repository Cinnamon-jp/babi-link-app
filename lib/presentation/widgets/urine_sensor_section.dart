// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/urine_sensor_data.dart';

/// おむつセンサー（尿素量 %・尿 pH）を表示する 2 列レスポンシブセクション（文字量削減 v3）。
///
/// 見出し行と「目安 x–y」行を削除し、4 数値目盛り（最小・目安下限・目安上限・最大）を
/// `_RangeGaugePainter` 内で直接描画する。泣き声の音声データは UI 上に表示しない。
class UrineSensorSection extends StatelessWidget {
  const UrineSensorSection({
    super.key,
    required this.snapshot,
    required this.nowUtc,
  });

  final UrineSensorSnapshot snapshot;
  final DateTime nowUtc;

  @override
  Widget build(BuildContext context) {
    final ureaUsable = snapshot.isUreaUsable(nowUtc);
    final phUsable = snapshot.isPhUsable(nowUtc);
    final ureaStatus = snapshot.ureaStatus(nowUtc);
    final phStatus = snapshot.phStatus(nowUtc);

    final ureaCard = _MetricGaugeCard(
      key: const Key('urea_metric_card'),
      title: '尿素量',
      valueText:
          ureaUsable ? '${snapshot.ureaPercent!.toStringAsFixed(1)}%' : '--',
      value: ureaUsable ? snapshot.ureaPercent : null,
      min: AnalysisThresholds.ureaDisplayMinPercent,
      max: AnalysisThresholds.ureaDisplayMaxPercent,
      minLabel: '0',
      maxLabel: '5%',
      targetMinLabel:
          AnalysisThresholds.ureaTargetMinPercent.toStringAsFixed(1),
      targetMaxLabel:
          AnalysisThresholds.ureaTargetMaxPercent.toStringAsFixed(1),
      semanticsTargetLabel:
          '目安 ${AnalysisThresholds.ureaTargetMinPercent.toStringAsFixed(1)}–${AnalysisThresholds.ureaTargetMaxPercent.toStringAsFixed(1)}%',
      targetMin: AnalysisThresholds.ureaTargetMinPercent,
      targetMax: AnalysisThresholds.ureaTargetMaxPercent,
      status: ureaStatus,
      statusLabel: ureaStatus.ureaLabel,
    );

    final phCard = _MetricGaugeCard(
      key: const Key('ph_metric_card'),
      title: '尿 pH',
      valueText: phUsable ? snapshot.ph!.toStringAsFixed(1) : '--',
      value: phUsable ? snapshot.ph : null,
      min: AnalysisThresholds.phDisplayMin,
      max: AnalysisThresholds.phDisplayMax,
      minLabel: AnalysisThresholds.phDisplayMin.toStringAsFixed(1),
      maxLabel: AnalysisThresholds.phDisplayMax.toStringAsFixed(1),
      targetMinLabel: AnalysisThresholds.phTargetMin.toStringAsFixed(1),
      targetMaxLabel: AnalysisThresholds.phTargetMax.toStringAsFixed(1),
      semanticsTargetLabel:
          '目安 ${AnalysisThresholds.phTargetMin.toStringAsFixed(1)}–${AnalysisThresholds.phTargetMax.toStringAsFixed(1)}',
      targetMin: AnalysisThresholds.phTargetMin,
      targetMax: AnalysisThresholds.phTargetMax,
      status: phStatus,
      statusLabel: phStatus.phLabel,
    );

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isSingleColumn = width < 360 || textScale >= 1.20;

    if (isSingleColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ureaCard,
          const SizedBox(height: 10),
          phCard,
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ureaCard),
          const SizedBox(width: 10),
          Expanded(child: phCard),
        ],
      ),
    );
  }
}

class _MetricGaugeCard extends StatelessWidget {
  const _MetricGaugeCard({
    super.key,
    required this.title,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.minLabel,
    required this.maxLabel,
    required this.targetMinLabel,
    required this.targetMaxLabel,
    required this.semanticsTargetLabel,
    required this.targetMin,
    required this.targetMax,
    required this.status,
    required this.statusLabel,
  });

  final String title;
  final String valueText;
  final double? value;
  final double min;
  final double max;
  final String minLabel;
  final String maxLabel;
  final String targetMinLabel;
  final String targetMaxLabel;
  final String semanticsTargetLabel;
  final double targetMin;
  final double targetMax;
  final UrineMetricStatus status;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final textScaler = MediaQuery.textScalerOf(context);

    final (IconData statusIcon, StatusBadgeColors statusColors) =
        switch (status) {
      UrineMetricStatus.inRange => (
          Icons.check_rounded,
          palette.inRange,
        ),
      UrineMetricStatus.low => (
          Icons.arrow_downward_rounded,
          palette.low,
        ),
      UrineMetricStatus.high => (
          Icons.warning_amber_rounded,
          palette.high,
        ),
      UrineMetricStatus.unknown => (
          Icons.help_outline_rounded,
          palette.unknown,
        ),
    };

    final rangeLabelStyle = (theme.textTheme.labelSmall ?? const TextStyle())
        .copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      height: 1.2,
      color: theme.colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final endpointLabelStyle = (theme.textTheme.labelSmall ?? const TextStyle())
        .copyWith(
      fontSize: 10.5,
      fontWeight: FontWeight.w400,
      height: 1.2,
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // OEM フォントの行送り増による下端クリップを防ぐため、1.35 倍の余白を確保する。
    final paintHeight =
        16.0 + 4.0 + textScaler.scale(11.0 * 1.35).ceilToDouble();

    return Semantics(
      container: true,
      label: '$title $valueText $statusLabel、$semanticsTargetLabel',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.readOnlyCardBorder),
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1行目: 指標名 + インライン状態ラベル
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusIcon,
                              size: 13,
                              color: statusColors.foreground,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              statusLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                color: statusColors.foreground,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // 2行目: 主数値（tabularFigures + FittedBox 保護）
              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    valueText,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // 3行目: スリムゲージ＋4 数値目盛り（境界縦線真下優先描画）
              SizedBox(
                height: paintHeight,
                width: double.infinity,
                child: CustomPaint(
                  painter: _RangeGaugePainter(
                    value: value,
                    min: min,
                    max: max,
                    targetMin: targetMin,
                    targetMax: targetMax,
                    minLabel: minLabel,
                    maxLabel: maxLabel,
                    targetMinLabel: targetMinLabel,
                    targetMaxLabel: targetMaxLabel,
                    rangeLabelStyle: rangeLabelStyle,
                    endpointLabelStyle: endpointLabelStyle,
                    textScaler: textScaler,
                    trackColor: palette.gaugeTrack,
                    targetColor: palette.gaugeTargetRange,
                    boundaryColor: palette.gaugeBoundaryMarker,
                    markerColor: statusColors.foreground,
                    markerOutlineColor: theme.colorScheme.surfaceContainerLowest,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeGaugePainter extends CustomPainter {
  const _RangeGaugePainter({
    required this.value,
    required this.min,
    required this.max,
    required this.targetMin,
    required this.targetMax,
    required this.minLabel,
    required this.maxLabel,
    required this.targetMinLabel,
    required this.targetMaxLabel,
    required this.rangeLabelStyle,
    required this.endpointLabelStyle,
    required this.textScaler,
    required this.trackColor,
    required this.targetColor,
    required this.boundaryColor,
    required this.markerColor,
    required this.markerOutlineColor,
  });

  final double? value;
  final double min;
  final double max;
  final double targetMin;
  final double targetMax;
  final String minLabel;
  final String maxLabel;
  final String targetMinLabel;
  final String targetMaxLabel;
  final TextStyle rangeLabelStyle;
  final TextStyle endpointLabelStyle;
  final TextScaler textScaler;
  final Color trackColor;
  final Color targetColor;
  final Color boundaryColor;
  final Color markerColor;
  final Color markerOutlineColor;

  static const double _gaugeBandHeight = 16.0;
  static const double _labelGapTop = 4.0;
  static const double _minTickHorizontalGap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final span = max - min;
    if (span <= 0 || size.width <= 0) return;

    const barHeight = 7.0;
    final barTop = (_gaugeBandHeight - barHeight) / 2;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, barTop, size.width, barHeight),
      const Radius.circular(barHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    final targetStartX = ((targetMin - min) / span).clamp(0.0, 1.0) * size.width;
    final targetEndX = ((targetMax - min) / span).clamp(0.0, 1.0) * size.width;
    final targetRect = Rect.fromLTRB(
      targetStartX,
      barTop,
      targetEndX,
      barTop + barHeight,
    );
    canvas.drawRect(targetRect, Paint()..color = targetColor);

    // 色覚多様性対応: 目安範囲の両端を縦線マーカーで明示する。
    final boundaryPaint = Paint()
      ..color = boundaryColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(targetStartX, barTop - 2.5),
      Offset(targetStartX, barTop + barHeight + 2.5),
      boundaryPaint,
    );
    canvas.drawLine(
      Offset(targetEndX, barTop - 2.5),
      Offset(targetEndX, barTop + barHeight + 2.5),
      boundaryPaint,
    );

    final current = value;
    if (current != null && current.isFinite) {
      final markerX = ((current - min) / span).clamp(0.0, 1.0) * size.width;
      final center = Offset(markerX, _gaugeBandHeight / 2);
      canvas.drawCircle(center, 6.8, Paint()..color = markerOutlineColor);
      canvas.drawCircle(center, 4.9, Paint()..color = markerColor);
    }

    // 下段 4 数値目盛り: 境界数値（targetMin / targetMax）の縦線真下位置を最優先で維持する。
    final labelY = _gaugeBandHeight + _labelGapTop;

    final targetMinPainter = _layoutText(targetMinLabel, rangeLabelStyle);
    final targetMaxPainter = _layoutText(targetMaxLabel, rangeLabelStyle);

    final targetMinX = (targetStartX - targetMinPainter.width / 2)
        .clamp(0.0, (size.width - targetMinPainter.width).clamp(0.0, size.width));
    final targetMaxX = (targetEndX - targetMaxPainter.width / 2)
        .clamp(0.0, (size.width - targetMaxPainter.width).clamp(0.0, size.width));

    targetMinPainter.paint(canvas, Offset(targetMinX, labelY));
    targetMaxPainter.paint(canvas, Offset(targetMaxX, labelY));

    // 両端ラベルは間隔 < 3dp の極端条件のみ段階縮小（必要時は省略）して境界位置を壊さない。
    _paintEndpointLabel(
      canvas: canvas,
      text: minLabel,
      availableWidth: targetMinX - _minTickHorizontalGap,
      isLeft: true,
      totalWidth: size.width,
      labelY: labelY,
    );
    _paintEndpointLabel(
      canvas: canvas,
      text: maxLabel,
      availableWidth:
          size.width - (targetMaxX + targetMaxPainter.width) - _minTickHorizontalGap,
      isLeft: false,
      totalWidth: size.width,
      labelY: labelY,
    );
  }

  TextPainter _layoutText(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    return painter;
  }

  void _paintEndpointLabel({
    required Canvas canvas,
    required String text,
    required double availableWidth,
    required bool isLeft,
    required double totalWidth,
    required double labelY,
  }) {
    if (availableWidth <= 0) return;
    final baseFontSize = endpointLabelStyle.fontSize ?? 10.5;
    for (final factor in const [1.0, 0.85, 0.72]) {
      final candidateStyle = factor == 1.0
          ? endpointLabelStyle
          : endpointLabelStyle.copyWith(fontSize: baseFontSize * factor);
      final painter = _layoutText(text, candidateStyle);
      if (painter.width <= availableWidth) {
        final dx = isLeft ? 0.0 : totalWidth - painter.width;
        painter.paint(canvas, Offset(dx, labelY));
        return;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RangeGaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.targetMin != targetMin ||
        oldDelegate.targetMax != targetMax ||
        oldDelegate.minLabel != minLabel ||
        oldDelegate.maxLabel != maxLabel ||
        oldDelegate.targetMinLabel != targetMinLabel ||
        oldDelegate.targetMaxLabel != targetMaxLabel ||
        oldDelegate.rangeLabelStyle != rangeLabelStyle ||
        oldDelegate.endpointLabelStyle != endpointLabelStyle ||
        oldDelegate.textScaler != textScaler ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.targetColor != targetColor ||
        oldDelegate.boundaryColor != boundaryColor ||
        oldDelegate.markerColor != markerColor ||
        oldDelegate.markerOutlineColor != markerOutlineColor;
  }
}
