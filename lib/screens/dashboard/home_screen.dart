import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_preferences_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/balance_card.dart';
import '../../widgets/spending_chart.dart';
import '../../widgets/transaction_tile.dart';
import '../transactions/add_transaction_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';

  DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatMonth(DateTime date) => DateFormat('MMMM yyyy').format(date);

  List<DateTime> _getAvailableMonths(List<TransactionModel> transactions) {
    final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);

    if (transactions.isEmpty) {
      return [currentMonth];
    }

    final sortedMonths = transactions
        .map((t) => DateTime(t.date.year, t.date.month))
        .toList()
      ..sort((a, b) => a.compareTo(b));

    final firstMonth = sortedMonths.first.isBefore(currentMonth)
        ? sortedMonths.first
        : currentMonth;
    final lastMonth = sortedMonths.last.isAfter(currentMonth)
        ? sortedMonths.last
        : currentMonth;

    final totalMonths =
        (lastMonth.year - firstMonth.year) * 12 +
            lastMonth.month -
            firstMonth.month +
            1;

    return List.generate(
      totalMonths.clamp(1, 240),
      (index) => DateTime(firstMonth.year, firstMonth.month + index),
    ).reversed.toList();
  }

  void _changeMonth(int difference) {
    final transactions = ref.read(transactionsProvider);
    final availableMonths = _getAvailableMonths(transactions);

    final currentIndex = availableMonths.indexWhere(
      (month) =>
          month.year == _selectedMonth.year &&
          month.month == _selectedMonth.month,
    );

    if (currentIndex == -1) return;

    final newIndex = currentIndex - difference;
    if (newIndex < 0 || newIndex >= availableMonths.length) return;

    setState(() {
      _selectedMonth = availableMonths[newIndex];
      _searchController.clear();
      _selectedCategory = 'All';
    });
  }

  List<TransactionModel> _filterTransactions(
    List<TransactionModel> transactions,
  ) {
    final searchText = _searchController.text.trim().toLowerCase();

    return transactions.where((transaction) {
      final matchesSearch = searchText.isEmpty ||
          transaction.title.toLowerCase().contains(searchText) ||
          transaction.category.toLowerCase().contains(searchText) ||
          (transaction.note?.toLowerCase().contains(searchText) ?? false);

      final matchesCategory = _selectedCategory == 'All' ||
          transaction.category == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _openTransactionScreen({TransactionModel? transaction}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: transaction),
      ),
    );
  }

  Future<void> _deleteTransaction(
    BuildContext context,
    String id,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Transaction?'),
        content: Text('Are you sure you want to delete "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(transactionsProvider.notifier).deleteTransaction(id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction deleted successfully')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete transaction: $e'),
          backgroundColor: AppColors.expense,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final primary = Theme.of(context).colorScheme.primary;
    final preferences = ref.watch(appPreferencesProvider);
    final authState = ref.watch(authProvider);
    final transactions = ref.watch(transactionsProvider);
    final budgets = ref.watch(budgetsProvider);
    final currencySymbol = preferences.currencySymbol;

    final allTimeIncome = transactions
        .where((item) => item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final allTimeExpense = transactions
        .where((item) => !item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final allTimeBalance = allTimeIncome - allTimeExpense;

    final monthlyTransactions = transactions.where((item) {
      return item.date.year == _selectedMonth.year &&
          item.date.month == _selectedMonth.month;
    }).toList();

    final monthlyIncome = monthlyTransactions
        .where((item) => item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);
    final monthlyExpense = monthlyTransactions
        .where((item) => !item.isIncome)
        .fold<double>(0, (sum, item) => sum + item.amount);

    final monthlyIncomeCount =
        monthlyTransactions.where((item) => item.isIncome).length;
    final monthlyExpenseCount =
        monthlyTransactions.where((item) => !item.isIncome).length;

    // Check exceeded budgets for the selected month.
    final exceededCategories = <String>[];
    final selectedMonthBudgets = budgets.where(
      (b) => b.month == _selectedMonth.month && b.year == _selectedMonth.year,
    );
    for (final budget in selectedMonthBudgets) {
      final spent = monthlyTransactions
          .where(
            (t) =>
                !t.isIncome &&
                t.category.toLowerCase() == budget.category.toLowerCase(),
          )
          .fold<double>(0, (sum, t) => sum + t.amount);
      if (spent > budget.amount) {
        exceededCategories.add(budget.category);
      }
    }

    final recentTransactions = [...monthlyTransactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final filteredTransactions = _filterTransactions(recentTransactions);
    final availableMonths = _getAvailableMonths(transactions);

    final effectiveSelectedMonth = availableMonths.firstWhere(
      (month) =>
          month.year == _selectedMonth.year &&
          month.month == _selectedMonth.month,
      orElse: () => availableMonths.first,
    );

    if (effectiveSelectedMonth != _selectedMonth) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _selectedMonth = effectiveSelectedMonth);
      });
    }

    final canGoToNewerMonth =
        availableMonths.first.isAfter(effectiveSelectedMonth);
    final canGoToOlderMonth =
        availableMonths.last.isBefore(effectiveSelectedMonth);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dashboard Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preferences.profileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: authState.isCloudUser
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: authState.isCloudUser
                          ? AppColors.primary.withValues(alpha: 0.4)
                          : colors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        authState.isCloudUser
                            ? Icons.cloud_done_rounded
                            : Icons.offline_pin_outlined,
                        size: 15,
                        color: authState.isCloudUser
                            ? primary
                            : colors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        authState.isCloudUser ? 'Synced' : 'Guest',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: authState.isCloudUser
                              ? primary
                              : colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            BalanceCard(
              balance: allTimeBalance,
              income: allTimeIncome,
              expense: allTimeExpense,
            ),

            if (exceededCategories.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.expense.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.expense.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.expense,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Budget limit crossed for ${exceededCategories.join(', ')} in ${_formatMonth(effectiveSelectedMonth)}.',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 26),

            // Monthly Selector
            const Text(
              'Monthly Overview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed:
                        canGoToOlderMonth ? () => _changeMonth(-1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: primary,
                    tooltip: 'Previous month',
                  ),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<DateTime>(
                        value: effectiveSelectedMonth,
                        isExpanded: true,
                        alignment: Alignment.center,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: primary,
                        ),
                        items: availableMonths.map((month) {
                          return DropdownMenuItem<DateTime>(
                            value: month,
                            child: Center(
                              child: Text(
                                _formatMonth(month),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedMonth = value;
                            _searchController.clear();
                            _selectedCategory = 'All';
                          });
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: canGoToNewerMonth ? () => _changeMonth(1) : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: primary,
                    tooltip: 'Next month',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Monthly Summary Cards
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Monthly Income',
                    amount: monthlyIncome,
                    currencySymbol: currencySymbol,
                    icon: Icons.trending_up_rounded,
                    color: AppColors.income,
                    count: monthlyIncomeCount,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'Monthly Expense',
                    amount: monthlyExpense,
                    currencySymbol: currencySymbol,
                    icon: Icons.trending_down_rounded,
                    color: AppColors.expense,
                    count: monthlyExpenseCount,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 26),

            // Monthly Spending Chart
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Weekly Spending',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _formatMonth(effectiveSelectedMonth),
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SpendingChart(selectedMonth: effectiveSelectedMonth),

            const SizedBox(height: 26),

            // Monthly Transactions Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Monthly Transactions',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${monthlyTransactions.length} records',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.filter_list_rounded, color: primary, size: 20),
                  const SizedBox(width: 10),
                  const Text(
                    'Category:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        items: AppCategories.allFilterCategories
                            .map(
                              (category) => DropdownMenuItem<String>(
                                value: category,
                                child: Text(category),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedCategory = value);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (monthlyTransactions.isEmpty)
              _EmptyCard(
                icon: Icons.receipt_long_outlined,
                title: 'No transactions this month',
                subtitle:
                    'Tap the + button to add your first record for ${_formatMonth(effectiveSelectedMonth)}.',
              )
            else if (filteredTransactions.isEmpty)
              const _EmptyCard(
                icon: Icons.search_off_rounded,
                title: 'No matching transactions',
                subtitle: 'Try a different search keyword or category filter.',
              )
            else ...[
              Text(
                '${filteredTransactions.length} transactions found',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 10),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredTransactions.length,
                itemBuilder: (context, index) {
                  final item = filteredTransactions[index];
                  return TransactionTile(
                    transaction: item,
                    onEdit: () => _openTransactionScreen(transaction: item),
                    onDelete: () =>
                        _deleteTransaction(context, item.id, item.title),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final String currencySymbol;
  final IconData icon;
  final Color color;
  final int count;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currencySymbol,
    required this.icon,
    required this.color,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fmt = NumberFormat('#,##0.##');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$currencySymbol${fmt.format(amount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$count ${count == 1 ? 'record' : 'records'}',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: colors.textSecondary),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
