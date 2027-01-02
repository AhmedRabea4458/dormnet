import 'dart:math';

import 'package:flutter/material.dart';

import '../../features/analytics/domain/entities/usage_data.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme/netscope_design_system.dart';
import '../utils/formatters.dart';

/// Daily usage bar chart shared by the Dashboard overview and the History
/// Usage Analysis tab.
///
/// Renders compact Y-axis scale ticks with dashed guide lines, rounded daily
/// bars (highlighting the peak usage day in `semantic.analytics`), and tabular
/// X-axis date labels without overflowing narrow screens.
class UsageBarChart extends StatelessWidget {
  final List<DailyUsage> dailyUsage;
  final double height;
  final bool showYAxis;

  static const double _maxBarWidth = 24;

  const UsageBarChart({
    super.key,
    required this.dailyUsage,
    this.height = 128,
    this.showYAxis = true,
  });

  static ({int maxScaleBytes, String topLabel, String midLabel}) _resolveScale(
    int maxBytes,
    AppLocalizations l10n,
  ) {
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    final locale = l10n.localeName;
    final isNonEn = !locale.startsWith('en');

    String formatNumber(double v) {
      if (v % 1 == 0) {
        return AppFormatters.formatInt(v.toInt(), locale: locale);
      }
      if (isNonEn) {
        return AppFormatters.formatPercentNumber(
          v,
          decimals: 1,
          locale: locale,
        );
      }
      return v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    }

    if (maxBytes <= 0) {
      return (
        maxScaleBytes: gb,
        topLabel: '${formatNumber(1)}${l10n.chartUnitG}',
        midLabel: formatNumber(0.5),
      );
    }

    int unitBytes;
    String unitSuffix;
    if (maxBytes >= gb ~/ 2) {
      unitBytes = gb;
      unitSuffix = l10n.chartUnitG;
    } else if (maxBytes >= mb ~/ 2) {
      unitBytes = mb;
      unitSuffix = l10n.chartUnitM;
    } else if (maxBytes >= kb ~/ 2) {
      unitBytes = kb;
      unitSuffix = l10n.chartUnitK;
    } else {
      unitBytes = 1;
      unitSuffix = l10n.chartUnitB;
    }

    final rawUnits = maxBytes / unitBytes;
    const steps = <double>[1, 2, 4, 5, 10, 20, 50, 100, 200, 500, 1000];
    double chosen = steps.last;
    for (final step in steps) {
      if (rawUnits <= step) {
        chosen = step;
        break;
      }
    }
    if (rawUnits > steps.last) {
      chosen = (rawUnits / 100).ceil() * 100.0;
    }

    String formatTick(double v, {required bool includeSuffix}) {
      final numStr = formatNumber(v);
      return includeSuffix ? '$numStr$unitSuffix' : numStr;
    }

    return (
      maxScaleBytes: (chosen * unitBytes).round(),
      topLabel: formatTick(chosen, includeSuffix: true),
      midLabel: formatTick(chosen / 2, includeSuffix: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final isDark = theme.brightness == Brightness.dark;

    if (dailyUsage.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            l10n.noUsageDataPeriod,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final maxBytes = dailyUsage.map((d) => d.totalBytes).reduce(max);
    final scale = _resolveScale(maxBytes, l10n);
    final zeroLabel = AppFormatters.formatInt(0, locale: locale);
    final count = dailyUsage.length;

    final labelInterval = count > 14 ? (count > 20 ? 4 : 2) : 1;
    final compactDayOnly = count <= 14;

    final peakBarColor = semantic.analytics;
    final regularBarColor = isDark
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
        : colorScheme.primary.withValues(alpha: 0.42);

    const xAxisHeight = 20.0;
    final plotHeight = (height - xAxisHeight).clamp(40.0, height);
    final axisStyle = textStyles.monoSm.copyWith(
      fontSize: 10.5,
      color: colorScheme.onSurfaceVariant,
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          if (showYAxis) ...[
            SizedBox(
              width: 30,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(bottom: xAxisHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(scale.topLabel, style: axisStyle),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(scale.midLabel, style: axisStyle),
                    ),
                    Text(zeroLabel, style: axisStyle),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: plotHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _ChartGridPainter(
                            lineColor: colorScheme.outlineVariant.withValues(
                              alpha: isDark ? 0.55 : 0.7,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(count, (index) {
                          final day = dailyUsage[index];
                          final isPeak =
                              maxBytes > 0 && day.totalBytes == maxBytes;
                          final ratio = scale.maxScaleBytes > 0
                              ? (day.totalBytes / scale.maxScaleBytes)
                              : 0.0;
                          final heightFactor = day.totalBytes > 0
                              ? ratio.clamp(0.06, 1.0)
                              : 0.0;

                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 2.5),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  widthFactor: 1.0,
                                  heightFactor: heightFactor,
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: _maxBarWidth,
                                      ),
                                      child: SizedBox.expand(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: isPeak
                                                ? peakBarColor
                                                : regularBarColor,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(6),
                                              bottom: Radius.circular(2),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: xAxisHeight,
                  child: Row(
                    children: List.generate(count, (index) {
                      final day = dailyUsage[index];
                      final isPeak =
                          maxBytes > 0 && day.totalBytes == maxBytes;
                      final isFirst = index == 0;
                      final isLast = index == count - 1;
                      final isStep = index % labelInterval == 0;
                      final showLabel = isFirst || isLast || isStep;
                      final label = compactDayOnly
                          ? AppFormatters.formatInt(
                              day.date.day,
                              locale: locale,
                            )
                          : AppFormatters.formatChartMonthDay(
                              day.date,
                              locale: locale,
                            );

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: showLabel
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    style: axisStyle.copyWith(
                                      color: isPeak
                                          ? colorScheme.onSurface
                                          : colorScheme.onSurfaceVariant,
                                      fontWeight: isPeak
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ChartGridPainter extends CustomPainter {
  final Color lineColor;

  const _ChartGridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final dashedPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;

    void drawDashedHorizontal(double y) {
      const dashWidth = 3.0;
      const dashSpace = 3.0;
      double startX = 0;
      while (startX < size.width) {
        final endX = min(startX + dashWidth, size.width);
        canvas.drawLine(Offset(startX, y), Offset(endX, y), dashedPaint);
        startX += dashWidth + dashSpace;
      }
    }

    drawDashedHorizontal(0.5);
    drawDashedHorizontal(size.height * 0.5);

    // Baseline at 0
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      dashedPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
