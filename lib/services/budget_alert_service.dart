import '../models/budget_model.dart';
import '../models/transaction_model.dart';

class BudgetAlertInfo {
  final String category;
  final double spent;
  final double limit;
  final String currencySymbol;

  const BudgetAlertInfo({
    required this.category,
    required this.spent,
    required this.limit,
    required this.currencySymbol,
  });

  double get exceededBy => (spent - limit).clamp(0, double.infinity);

  double get percentUsed => limit > 0 ? (spent / limit) * 100 : 100;

  String get shortMessage =>
      'Budget limit crossed for $category! '
      'Spent $currencySymbol${spent.toStringAsFixed(0)} / '
      '$currencySymbol${limit.toStringAsFixed(0)} '
      '(exceeded by $currencySymbol${exceededBy.toStringAsFixed(0)}).';
}

class BudgetAlertService {
  BudgetAlertService._();

  /// Checks whether [savedTransaction] causes its monthly category budget
  /// to be exceeded. Returns [BudgetAlertInfo] if the limit is crossed.
  static BudgetAlertInfo? checkBudgetExceeded({
    required TransactionModel savedTransaction,
    required List<TransactionModel> existingTransactions,
    required List<BudgetModel> budgets,
    required String currencySymbol,
  }) {
    if (savedTransaction.isIncome) return null;

    final txMonth = savedTransaction.date.month;
    final txYear = savedTransaction.date.year;
    final txCategoryLower = savedTransaction.category.trim().toLowerCase();

    BudgetModel? matchingBudget;
    for (final budget in budgets) {
      if (budget.month == txMonth &&
          budget.year == txYear &&
          budget.category.trim().toLowerCase() == txCategoryLower) {
        matchingBudget = budget;
        break;
      }
    }

    if (matchingBudget == null || matchingBudget.amount <= 0) {
      return null;
    }

    // Build effective transaction list ensuring the saved record is counted once.
    final withoutCurrent = existingTransactions.where(
      (item) => savedTransaction.id.isEmpty || item.id != savedTransaction.id,
    );

    final totalSpent = [...withoutCurrent, savedTransaction]
        .where(
          (item) =>
              !item.isIncome &&
              item.date.year == txYear &&
              item.date.month == txMonth &&
              item.category.trim().toLowerCase() == txCategoryLower,
        )
        .fold<double>(0.0, (sum, item) => sum + item.amount);

    if (totalSpent > matchingBudget.amount) {
      return BudgetAlertInfo(
        category: matchingBudget.category,
        spent: totalSpent,
        limit: matchingBudget.amount,
        currencySymbol: currencySymbol,
      );
    }

    return null;
  }
}
