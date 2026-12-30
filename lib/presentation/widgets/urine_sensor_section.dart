// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/urine_sensor_data.dart';

/// おむつセンサー（尿素量 %・尿 pH）を表示する 2 列レスポンシブセクション（v3 刷新）。
///
/// 泣き声の音声データは今回対象外のため UI 上に一切表示しない。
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
    final theme = Theme.of(context);
    final palette = context.babiPalette;
    final isConnected = snapshot.status == SensorConnectionStatus.connected;
    final isStale = isConnected && snapshot.isStale(nowUtc);

    final (String connectionText, Color dotColor) = switch (snapshot.status) {
      SensorConnectionStatus.connected when isStale => (
          '鮮度切れ',
          palette.high.foreground,
        ),
      SensorConnectionStatus.connected => (
          '接続済',
          palette.inRange.foreground,
        ),
      SensorConnectionStatus.connecting => (
          '接続中',
          palette.low.foreground,
        ),
      SensorConnectionStatus.disconnected => (
          '未接続',
          palette.unknown.foreground,
        ),
      SensorConnectionStatus.error => (
          'エラー',
          palette.high.foreground,
        ),
    };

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
      targetLabel:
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
      targetLabel:
          '目安 ${AnalysisThresholds.phTargetMin.toStringAsFixed(1)}–${AnalysisThresholds.phTargetMax.toStringAsFixed(1)}',
      targetMin: AnalysisThresholds.phTargetMin,
      targetMax: AnalysisThresholds.phTargetMax,
      status: phStatus,
      statusLabel: phStatus.phLabel,
    );

    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isSingleColumn = width < 360 || textScale >= 1.20;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'おむつセンサー（仮目安）',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              label: 'センサー状態: $connectionText',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    connectionText,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12,
                      color: dotColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (isSingleColumn) ...[
          ureaCard,
          const SizedBox(height: 10),
          phCard,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: ureaCard),
                const SizedBox(width: 10),
                Expanded(child: phCard),
              ],
            ),
          ),
      ],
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
    required this.targetLabel,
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
  final String targetLabel;
  final double targetMin;
  final double targetMax;
  final UrineMetricStatus status;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;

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

    return Semantics(
      container: true,
      label: '$title $valueText $statusLabel、$targetLabel',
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
              // 3行目: スリムゲージ（境界線マーカー付き）
              SizedBox(
                height: 16,
                width: double.infinity,
                child: CustomPaint(
                  painter: _RangeGaugePainter(
                    value: value,
                    min: min,
                    max: max,
                    targetMin: targetMin,
                    targetMax: targetMax,
                    trackColor: palette.gaugeTrack,
                    targetColor: palette.gaugeTargetRange,
                    boundaryColor: palette.gaugeBoundaryMarker,
                    markerColor: statusColors.foreground,
                    markerOutlineColor: theme.colorScheme.surfaceContainerLowest,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // 4行目: スケール行（最小・中央目安・最大を FittedBox 保護）
              Row(
                children: [
                  Text(
                    minLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        targetLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    maxLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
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
  final Color trackColor;
  final Color targetColor;
  final Color boundaryColor;
  final Color markerColor;
  final Color markerOutlineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final span = max - min;
    if (span <= 0) return;

    const barHeight = 7.0;
    final barTop = (size.height - barHeight) / 2;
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
      final center = Offset(markerX, size.height / 2);
      canvas.drawCircle(center, 6.8, Paint()..color = markerOutlineColor);
      canvas.drawCircle(center, 4.9, Paint()..color = markerColor);
    }
  }

  @override
  bool shouldRepaint(covariant _RangeGaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.min != min ||
        oldDelegate.max != max ||
        oldDelegate.targetMin != targetMin ||
        oldDelegate.targetMax != targetMax ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.targetColor != targetColor ||
        oldDelegate.boundaryColor != boundaryColor ||
        oldDelegate.markerColor != markerColor ||
        oldDelegate.markerOutlineColor != markerOutlineColor;
  }
}
