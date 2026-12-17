import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/transaction_provider.dart';

class SpendingChart extends ConsumerWidget {
  final DateTime? selectedMonth;

  const SpendingChart({
    super.key,
    this.selectedMonth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final primary = Theme.of(context).colorScheme.primary;
    final currencySymbol = ref.watch(appPreferencesProvider).currencySymbol;
    final transactions = ref.watch(transactionsProvider);
    final fmt = NumberFormat('#,##0.##');

    final now = DateTime.now();
    final month = selectedMonth ?? DateTime(now.year, now.month);

    final weeklyExpenses = List<double>.filled(5, 0);

    for (final transaction in transactions) {
      if (transaction.isIncome) continue;
      if (transaction.date.year != month.year ||
          transaction.date.month != month.month) {
        continue;
      }

      final weekIndex = (transaction.date.day - 1) ~/ 7;
      if (weekIndex >= 0 && weekIndex < 5) {
        weeklyExpenses[weekIndex] += transaction.amount;
      }
    }

    final maxExpense = weeklyExpenses.fold<double>(
      0,
      (maximum, amount) => math.max(maximum, amount).toDouble(),
    );

    final maxY = maxExpense > 0 ? maxExpense * 1.25 : 1.0;
    final isCurrentMonth =
        month.year == now.year && month.month == now.month;
    final currentWeekIndex = (now.day - 1) ~/ 7;

    const weekLabels = ['1–7', '8–14', '15–21', '22–28', '29–31'];

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: maxExpense <= 0
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 38,
                    color: colors.textSecondary.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No expenses recorded for this month',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          : BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 3,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: colors.border.withValues(alpha: 0.6),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '$currencySymbol${fmt.format(rod.toY)}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= weekLabels.length) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            weekLabels[index],
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(5, (index) {
                  final isCurrentWeek =
                      isCurrentMonth && index == currentWeekIndex;

                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: weeklyExpenses[index],
                        width: 26,
                        color: isCurrentWeek
                            ? primary
                            : primary.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                          bottom: Radius.circular(3),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
    );
  }
}
