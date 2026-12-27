// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/urine_sensor_data.dart';

/// 尿センサーの 2 要素（尿素量 %・尿 pH）を表示するセクション。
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

    final (
      String connectionText,
      IconData connectionIcon,
      StatusBadgeColors badgeColors,
    ) = switch (snapshot.status) {
      SensorConnectionStatus.connected when isStale => (
          'データ鮮度切れ（6時間超）',
          Icons.schedule_rounded,
          palette.high,
        ),
      SensorConnectionStatus.connected => (
          'センサー接続済',
          Icons.sensors_rounded,
          palette.inRange,
        ),
      SensorConnectionStatus.connecting => (
          'センサー接続中',
          Icons.sensors_rounded,
          palette.low,
        ),
      SensorConnectionStatus.disconnected => (
          'センサー未接続',
          Icons.sensors_off_rounded,
          palette.unknown,
        ),
      SensorConnectionStatus.error => (
          'センサー読取エラー',
          Icons.error_outline_rounded,
          palette.high,
        ),
    };

    final ureaUsable = snapshot.isUreaUsable(nowUtc);
    final phUsable = snapshot.isPhUsable(nowUtc);
    final ureaStatus = snapshot.ureaStatus(nowUtc);
    final phStatus = snapshot.phStatus(nowUtc);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              '尿センサーデータ（仮目安）',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            _StatusBadge(
              icon: connectionIcon,
              label: connectionText,
              colors: badgeColors,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _MetricGaugeCard(
          key: const Key('urea_metric_card'),
          icon: Icons.water_drop_outlined,
          title: '尿の尿素量（仮）',
          valueText:
              ureaUsable ? '${snapshot.ureaPercent!.toStringAsFixed(1)}%' : '--',
          value: ureaUsable ? snapshot.ureaPercent : null,
          min: AnalysisThresholds.ureaDisplayMinPercent,
          max: AnalysisThresholds.ureaDisplayMaxPercent,
          targetMin: AnalysisThresholds.ureaTargetMinPercent,
          targetMax: AnalysisThresholds.ureaTargetMaxPercent,
          rangeHint:
              '目安: ${AnalysisThresholds.ureaTargetMinPercent.toStringAsFixed(1)}% 〜 ${AnalysisThresholds.ureaTargetMaxPercent.toStringAsFixed(1)}%',
          status: ureaStatus,
          statusLabel: ureaStatus.ureaLabel,
        ),
        const SizedBox(height: 12),
        _MetricGaugeCard(
          key: const Key('ph_metric_card'),
          icon: Icons.science_outlined,
          title: '尿の pH',
          valueText: phUsable ? snapshot.ph!.toStringAsFixed(1) : '--',
          value: phUsable ? snapshot.ph : null,
          min: AnalysisThresholds.phDisplayMin,
          max: AnalysisThresholds.phDisplayMax,
          targetMin: AnalysisThresholds.phTargetMin,
          targetMax: AnalysisThresholds.phTargetMax,
          rangeHint:
              '目安: ${AnalysisThresholds.phTargetMin.toStringAsFixed(1)} 〜 ${AnalysisThresholds.phTargetMax.toStringAsFixed(1)}',
          status: phStatus,
          statusLabel: phStatus.phLabel,
        ),
      ],
    );
  }
}

class _MetricGaugeCard extends StatelessWidget {
  const _MetricGaugeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.targetMin,
    required this.targetMax,
    required this.rangeHint,
    required this.status,
    required this.statusLabel,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final double? value;
  final double min;
  final double max;
  final double targetMin;
  final double targetMax;
  final String rangeHint;
  final UrineMetricStatus status;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.babiPalette;

    final (IconData statusIcon, StatusBadgeColors badgeColors) =
        switch (status) {
      UrineMetricStatus.inRange => (
          Icons.check_circle_outline_rounded,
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: theme.colorScheme.secondary),
                    const SizedBox(width: 8),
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
                _StatusBadge(
                  icon: statusIcon,
                  label: statusLabel,
                  colors: badgeColors,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 12,
              runSpacing: 4,
              children: [
                Semantics(
                  label: '$title $valueText $statusLabel',
                  child: Text(
                    valueText,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  rangeHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 22,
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
                  markerColor: badgeColors.foreground,
                  markerOutlineColor: theme.colorScheme.surfaceContainerLowest,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  min.toStringAsFixed(1),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  max.toStringAsFixed(1),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.colors,
  });

  final IconData icon;
  final String label;
  final StatusBadgeColors colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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

    const barHeight = 10.0;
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
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(targetStartX, barTop - 3),
      Offset(targetStartX, barTop + barHeight + 3),
      boundaryPaint,
    );
    canvas.drawLine(
      Offset(targetEndX, barTop - 3),
      Offset(targetEndX, barTop + barHeight + 3),
      boundaryPaint,
    );

    final current = value;
    if (current != null && current.isFinite) {
      final markerX = ((current - min) / span).clamp(0.0, 1.0) * size.width;
      final center = Offset(markerX, size.height / 2);
      canvas.drawCircle(center, 8.5, Paint()..color = markerOutlineColor);
      canvas.drawCircle(center, 6.2, Paint()..color = markerColor);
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
