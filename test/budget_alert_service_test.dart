import 'package:expense_tracker/models/budget_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/services/budget_alert_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetAlertService', () {
    final foodBudget = const BudgetModel(
      id: '2026_12_food',
      category: 'Food',
      amount: 5000,
      month: 12,
      year: 2026,
    );

    test('returns alert when expense crosses monthly category budget', () {
      final existing = [
        TransactionModel(
          id: '1',
          title: 'Groceries',
          category: 'Food',
          amount: 4200,
          date: DateTime(2026, 12, 5),
          isIncome: false,
        ),
      ];

      final newExpense = TransactionModel(
        id: '2',
        title: 'Dinner',
        category: 'Food',
        amount: 1200,
        date: DateTime(2026, 12, 10),
        isIncome: false,
      );

      final alert = BudgetAlertService.checkBudgetExceeded(
        savedTransaction: newExpense,
        existingTransactions: existing,
        budgets: [foodBudget],
        currencySymbol: '৳',
      );

      expect(alert, isNotNull);
      expect(alert!.category, 'Food');
      expect(alert.spent, 5400);
      expect(alert.limit, 5000);
      expect(alert.exceededBy, 400);
    });

    test('returns null when spending stays within budget', () {
      final newExpense = TransactionModel(
        id: '1',
        title: 'Lunch',
        category: 'Food',
        amount: 5000,
        date: DateTime(2026, 12, 10),
        isIncome: false,
      );

      final alert = BudgetAlertService.checkBudgetExceeded(
        savedTransaction: newExpense,
        existingTransactions: const [],
        budgets: [foodBudget],
        currencySymbol: '৳',
      );

      expect(alert, isNull);
    });

    test('ignores income transactions and does not double-count edits', () {
      final income = TransactionModel(
        id: '1',
        title: 'Bonus',
        category: 'Food',
        amount: 99999,
        date: DateTime(2026, 12, 10),
        isIncome: true,
      );

      expect(
        BudgetAlertService.checkBudgetExceeded(
          savedTransaction: income,
          existingTransactions: const [],
          budgets: [foodBudget],
          currencySymbol: '৳',
        ),
        isNull,
      );

      final original = TransactionModel(
        id: '10',
        title: 'Groceries',
        category: 'Food',
        amount: 4000,
        date: DateTime(2026, 12, 5),
        isIncome: false,
      );
      final edited = original.copyWith(amount: 4500);

      expect(
        BudgetAlertService.checkBudgetExceeded(
          savedTransaction: edited,
          existingTransactions: [original],
          budgets: [foodBudget],
          currencySymbol: '৳',
        ),
        isNull,
      );
    });
  });
}
