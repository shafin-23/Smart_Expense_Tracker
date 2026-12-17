import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';

/// Lightweight local persistence used on Web in Guest/Demo mode
/// (where SQLite wasm workers are not bundled).
class WebLocalStorage {
  WebLocalStorage._();

  static const String _transactionsKey = 'guest_transactions_v1';
  static const String _budgetsKey = 'guest_budgets_v1';

  static Future<List<TransactionModel>> loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_transactionsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        final id = (map['id'] as String?) ??
            DateTime.now().microsecondsSinceEpoch.toString();
        return TransactionModel.fromMap(id, map);
      }).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveTransactions(List<TransactionModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      items.map((item) => {'id': item.id, ...item.toMap()}).toList(),
    );
    await prefs.setString(_transactionsKey, encoded);
  }

  static Future<List<BudgetModel>> loadBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_budgetsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        final id = (map['id'] as String?) ??
            BudgetModel.buildCompositeKey(
              category: (map['category'] as String?) ?? 'Other',
              month: ((map['month'] as num?) ?? DateTime.now().month).toInt(),
              year: ((map['year'] as num?) ?? DateTime.now().year).toInt(),
            );
        return BudgetModel.fromMap(id, map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveBudgets(List<BudgetModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      items.map((item) => {'id': item.id, ...item.toMap()}).toList(),
    );
    await prefs.setString(_budgetsKey, encoded);
  }
}
