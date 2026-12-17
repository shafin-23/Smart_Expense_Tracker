import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_preferences_provider.dart';
import '../../providers/transaction_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _allTime = false;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  void _stepMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final primary = Theme.of(context).colorScheme.primary;
    final transactions = ref.watch(transactionsProvider);
    final currencySymbol = ref.watch(appPreferencesProvider).currencySymbol;
    final fmt = NumberFormat('#,##0.##');

    final scoped = _allTime
        ? transactions
        : transactions
            .where(
              (item) =>
                  item.date.year == _selectedMonth.year &&
                  item.date.month == _selectedMonth.month,
            )
            .toList();

    final expenses = scoped.where((item) => !item.isIncome).toList();
    final totalIncome = scoped
        .where((item) => item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final totalExpense =
        expenses.fold<double>(0, (sum, item) => sum + item.amount);

    final Map<String, double> categoryTotals = {};
    for (final item in expenses) {
      categoryTotals[item.category] =
          (categoryTotals[item.category] ?? 0) + item.amount;
    }

    final entries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analytics',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Understand where your money goes',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),

            // Period Toggle
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Monthly'),
                  selected: !_allTime,
                  onSelected: (_) => setState(() => _allTime = false),
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('All Time'),
                  selected: _allTime,
                  onSelected: (_) => setState(() => _allTime = true),
                ),
              ],
            ),

            if (!_allTime) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => _stepMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: primary,
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedMonth),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _stepMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: primary,
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Income vs Expense Strip
            Row(
              children: [
                Expanded(
                  child: _metricPill(
                    context,
                    label: 'Income',
                    value: '$currencySymbol${fmt.format(totalIncome)}',
                    color: AppColors.income,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricPill(
                    context,
                    label: 'Expense',
                    value: '$currencySymbol${fmt.format(totalExpense)}',
                    color: AppColors.expense,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Donut Chart Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  Text(
                    _allTime
                        ? 'Total Expenses (All Time)'
                        : 'Expenses — ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$currencySymbol${fmt.format(totalExpense)}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (totalExpense > 0)
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 48,
                          sections: List.generate(entries.length, (index) {
                            final entry = entries[index];
                            final percentage = entry.value / totalExpense * 100;
                            final sliceColor = AppCategories.colorFor(entry.key);

                            return PieChartSectionData(
                              value: entry.value,
                              color: sliceColor,
                              radius: 48,
                              title: percentage >= 6
                                  ? '${percentage.toStringAsFixed(0)}%'
                                  : '',
                              titleStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 160,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.pie_chart_outline_rounded,
                              size: 40,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No expense data for this period',
                              style: TextStyle(color: colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Category Breakdown',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),

            if (entries.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  'Add expenses to see your spending distribution by category.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary),
                ),
              )
            else
              ...entries.map((entry) {
                final share =
                    totalExpense == 0 ? 0.0 : entry.value / totalExpense;
                final catColor = AppCategories.colorFor(entry.key);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 36,
                            width: 36,
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              AppCategories.iconFor(entry.key),
                              color: catColor,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${(share * 100).toStringAsFixed(1)}% of expenses',
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '$currencySymbol${fmt.format(entry.value)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 7,
                          backgroundColor: colors.surfaceSubtle,
                          color: catColor,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _metricPill(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
