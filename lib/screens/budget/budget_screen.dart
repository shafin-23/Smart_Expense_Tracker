import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../models/budget_model.dart';
import '../../providers/app_preferences_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/notification_service.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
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
    final budgets = ref.watch(budgetsProvider);
    final transactions = ref.watch(transactionsProvider);
    final currencySymbol = ref.watch(appPreferencesProvider).currencySymbol;
    final fmt = NumberFormat('#,##0.##');

    final monthlyBudgets = budgets
        .where(
          (budget) =>
              budget.month == _selectedMonth.month &&
              budget.year == _selectedMonth.year,
        )
        .toList();

    final monthlyExpenses = transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              tx.date.year == _selectedMonth.year &&
              tx.date.month == _selectedMonth.month,
        )
        .toList();

    double getCategorySpent(String category) {
      return monthlyExpenses
          .where(
            (tx) => tx.category.toLowerCase() == category.toLowerCase(),
          )
          .fold<double>(0, (sum, tx) => sum + tx.amount);
    }

    final totalBudget = monthlyBudgets.fold<double>(
      0,
      (sum, budget) => sum + budget.amount,
    );
    final totalSpent = monthlyBudgets.fold<double>(
      0,
      (sum, budget) => sum + getCategorySpent(budget.category),
    );
    final remaining = totalBudget - totalSpent;
    final isOverBudget = remaining < 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Budget',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Set spending limits and get notified when crossed',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Month Selector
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

            const SizedBox(height: 18),

            // Monthly Summary Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isOverBudget
                      ? AppColors.expense.withValues(alpha: 0.45)
                      : colors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Monthly Budget',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$currencySymbol${fmt.format(totalBudget)}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _summaryItem(
                        context,
                        'Total Spent',
                        '$currencySymbol${fmt.format(totalSpent)}',
                        AppColors.warning,
                      ),
                      _summaryItem(
                        context,
                        isOverBudget ? 'Over Budget' : 'Remaining',
                        '$currencySymbol${fmt.format(remaining.abs())}',
                        isOverBudget ? AppColors.expense : AppColors.income,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: totalBudget > 0
                          ? (totalSpent / totalBudget).clamp(0.0, 1.0)
                          : 0,
                      minHeight: 10,
                      backgroundColor: colors.surfaceSubtle,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isOverBudget
                            ? AppColors.expense
                            : (totalBudget > 0 &&
                                    totalSpent / totalBudget >= 0.8)
                                ? AppColors.warning
                                : AppColors.income,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    totalBudget == 0
                        ? 'Add a category budget to start tracking limits.'
                        : isOverBudget
                            ? 'Budget limit crossed by $currencySymbol${fmt.format(remaining.abs())}!'
                            : 'You have used ${(totalSpent / totalBudget * 100).toStringAsFixed(1)}% of your budget.',
                    style: TextStyle(
                      color:
                          isOverBudget ? AppColors.expense : colors.textSecondary,
                      fontSize: 13,
                      fontWeight:
                          isOverBudget ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${monthlyBudgets.length} categories configured',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),

            // Category Heading
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Category Budgets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: () {
                    _showBudgetDialog(
                      context,
                      currencySymbol: currencySymbol,
                      getCategorySpent: getCategorySpent,
                    );
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Budget'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            if (monthlyBudgets.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 44,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No budgets for this month',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add a category budget to get instant alerts when you cross your spending limit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

            ...monthlyBudgets.map((budget) {
              final spent = getCategorySpent(budget.category);
              final left = budget.amount - spent;
              final overBudget = left < 0;
              final ratio = budget.amount > 0 ? spent / budget.amount : 0.0;
              final progress = ratio.clamp(0.0, 1.0);
              final barColor = overBudget
                  ? AppColors.expense
                  : ratio >= 0.8
                      ? AppColors.warning
                      : AppColors.income;
              final catColor = AppCategories.colorFor(budget.category);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: overBudget
                        ? AppColors.expense.withValues(alpha: 0.5)
                        : colors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 38,
                          width: 38,
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            AppCategories.iconFor(budget.category),
                            color: catColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            budget.category,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              _showBudgetDialog(
                                context,
                                budget: budget,
                                currencySymbol: currencySymbol,
                                getCategorySpent: getCategorySpent,
                              );
                            } else if (value == 'delete') {
                              try {
                                await ref
                                    .read(budgetsProvider.notifier)
                                    .deleteBudget(budget.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Budget deleted'),
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Unable to delete budget: $e'),
                                    backgroundColor: AppColors.expense,
                                  ),
                                );
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Spent: $currencySymbol${fmt.format(spent)}',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Limit: $currencySymbol${fmt.format(budget.amount)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: colors.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          overBudget ? 'Limit Crossed' : 'Remaining',
                          style: TextStyle(
                            color: barColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          '$currencySymbol${fmt.format(left.abs())}${overBudget ? ' over' : ' left'}',
                          style: TextStyle(
                            color: barColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    if (overBudget) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.expense.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.expense,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Your budget limit has been crossed!',
                              style: TextStyle(
                                color: AppColors.expense,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(
    BuildContext context,
    String title,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.appColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  void _showBudgetDialog(
    BuildContext context, {
    BudgetModel? budget,
    required String currencySymbol,
    required double Function(String category) getCategorySpent,
  }) {
    final categories = AppCategories.expenseCategories;
    String selectedCategory = budget?.category ?? categories.first;
    if (!categories.contains(selectedCategory)) {
      selectedCategory = categories.first;
    }

    final amountController = TextEditingController(
      text: budget != null ? budget.amount.toStringAsFixed(0) : '',
    );
    final isEditing = budget != null;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Budget' : 'Add Monthly Budget'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: categories
                        .map(
                          (category) => DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                    onChanged: isEditing
                        ? null
                        : (value) {
                            if (value != null) {
                              setDialogState(() => selectedCategory = value);
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Monthly Limit',
                      prefixText: '$currencySymbol ',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(
                      amountController.text.trim(),
                    );

                    if (amount == null || !amount.isFinite || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter a valid budget amount'),
                        ),
                      );
                      return;
                    }

                    try {
                      await ref.read(budgetsProvider.notifier).addBudget(
                            category: selectedCategory,
                            amount: amount,
                            month: budget?.month ?? _selectedMonth.month,
                            year: budget?.year ?? _selectedMonth.year,
                          );

                      final alreadySpent = getCategorySpent(selectedCategory);
                      if (alreadySpent > amount) {
                        await NotificationService.showBudgetExceeded(
                          notificationId: selectedCategory.hashCode,
                          category: selectedCategory,
                          spent: alreadySpent,
                          limit: amount,
                          currencySymbol: currencySymbol,
                        );
                      }

                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);

                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            alreadySpent > amount
                                ? 'Budget saved — note: $selectedCategory has already crossed this limit!'
                                : (isEditing
                                    ? 'Budget updated successfully'
                                    : 'Budget added successfully'),
                          ),
                          backgroundColor: alreadySpent > amount
                              ? AppColors.expense
                              : null,
                        ),
                      );
                    } catch (e) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Unable to save budget: $e'),
                          backgroundColor: AppColors.expense,
                        ),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    ).then((_) => amountController.dispose());
  }
}
