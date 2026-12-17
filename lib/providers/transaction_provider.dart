import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart' as db;
import '../core/providers/database_provider.dart';
import '../models/transaction_model.dart';
import '../services/budget_alert_service.dart';
import '../services/firestore_repository.dart';
import '../services/notification_service.dart';
import '../services/web_local_storage.dart';
import 'app_preferences_provider.dart';
import 'auth_provider.dart';
import 'budget_provider.dart';

final transactionsProvider =
    NotifierProvider<TransactionNotifier, List<TransactionModel>>(
  TransactionNotifier.new,
);

class TransactionNotifier extends Notifier<List<TransactionModel>> {
  StreamSubscription<List<TransactionModel>>? _cloudSub;
  StreamSubscription<List<db.Transaction>>? _localSub;

  @override
  List<TransactionModel> build() {
    final authState = ref.watch(authProvider);

    ref.onDispose(() {
      _cloudSub?.cancel();
      _localSub?.cancel();
    });

    if (authState.isCloudUser) {
      final repo = FirestoreRepository();
      _cloudSub = repo.watchTransactions(authState.user!.uid).listen(
        (transactions) => state = transactions,
        onError: (error) =>
            debugPrint('Cloud transaction stream error: $error'),
      );
      return [];
    }

    if (authState.status == AuthStatus.guest) {
      if (kIsWeb) {
        Future.microtask(() async {
          state = await WebLocalStorage.loadTransactions();
        });
        return [];
      }

      final dao = ref.watch(transactionDaoProvider);
      _localSub = dao.watchTransactions().listen(
        (transactions) => state = transactions.map(_toModel).toList(),
        onError: (error) =>
            debugPrint('Local transaction stream error: $error'),
      );
      return [];
    }

    return [];
  }

  TransactionModel _toModel(db.Transaction transaction) {
    return TransactionModel(
      id: transaction.id.toString(),
      title: transaction.title,
      category: transaction.category,
      amount: transaction.amount,
      date: transaction.date,
      isIncome: transaction.type == 'income',
      note: transaction.note,
    );
  }

  /// Adds a transaction and returns a [BudgetAlertInfo] if it caused
  /// a monthly category budget limit to be crossed.
  Future<BudgetAlertInfo?> addTransaction(TransactionModel transaction) async {
    final authState = ref.read(authProvider);
    final existingSnapshot = List<TransactionModel>.from(state);
    TransactionModel savedTx = transaction;

    if (authState.isCloudUser) {
      final docId = await FirestoreRepository().addTransaction(
        authState.user!.uid,
        transaction,
      );
      savedTx = transaction.copyWith(id: docId);
    } else if (kIsWeb) {
      final generatedId = DateTime.now().microsecondsSinceEpoch.toString();
      savedTx = transaction.copyWith(id: generatedId);
      final updated = [savedTx, ...state]
        ..sort((a, b) => b.date.compareTo(a.date));
      state = updated;
      await WebLocalStorage.saveTransactions(updated);
    } else {
      final dao = ref.read(transactionDaoProvider);
      final localId = await dao.addTransaction(
        db.TransactionsCompanion.insert(
          title: transaction.title,
          amount: transaction.amount,
          category: transaction.category,
          type: transaction.isIncome ? 'income' : 'expense',
          date: transaction.date,
          note: Value(transaction.note),
        ),
      );
      savedTx = transaction.copyWith(id: localId.toString());
    }

    return _evaluateAndNotifyBudget(
      savedTransaction: savedTx,
      existingTransactions: existingSnapshot,
    );
  }

  /// Updates a transaction and returns a [BudgetAlertInfo] if the change
  /// causes a monthly category budget limit to be crossed.
  Future<BudgetAlertInfo?> updateTransaction(TransactionModel updated) async {
    final authState = ref.read(authProvider);
    final existingSnapshot = List<TransactionModel>.from(state);

    if (authState.isCloudUser) {
      await FirestoreRepository().updateTransaction(
        authState.user!.uid,
        updated,
      );
    } else if (kIsWeb) {
      final next = state
          .map((item) => item.id == updated.id ? updated : item)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      state = next;
      await WebLocalStorage.saveTransactions(next);
    } else {
      final transactionId = int.tryParse(updated.id);
      if (transactionId == null) return null;

      final dao = ref.read(transactionDaoProvider);
      final existing = await dao.getTransactionById(transactionId);
      if (existing == null) return null;

      await dao.updateTransaction(
        existing.copyWith(
          title: updated.title,
          amount: updated.amount,
          category: updated.category,
          type: updated.isIncome ? 'income' : 'expense',
          date: updated.date,
          note: Value(updated.note),
        ),
      );
    }

    return _evaluateAndNotifyBudget(
      savedTransaction: updated,
      existingTransactions: existingSnapshot,
    );
  }

  Future<void> deleteTransaction(String id) async {
    final authState = ref.read(authProvider);

    if (authState.isCloudUser) {
      await FirestoreRepository().deleteTransaction(authState.user!.uid, id);
      return;
    }

    if (kIsWeb) {
      final next = state.where((item) => item.id != id).toList();
      state = next;
      await WebLocalStorage.saveTransactions(next);
      return;
    }

    final transactionId = int.tryParse(id);
    if (transactionId == null) return;

    final dao = ref.read(transactionDaoProvider);
    await dao.deleteTransaction(transactionId);
  }

  Future<BudgetAlertInfo?> _evaluateAndNotifyBudget({
    required TransactionModel savedTransaction,
    required List<TransactionModel> existingTransactions,
  }) async {
    final budgets = ref.read(budgetsProvider);
    final currencySymbol = ref.read(appPreferencesProvider).currencySymbol;

    final alert = BudgetAlertService.checkBudgetExceeded(
      savedTransaction: savedTransaction,
      existingTransactions: existingTransactions,
      budgets: budgets,
      currencySymbol: currencySymbol,
    );

    if (alert != null) {
      await NotificationService.showBudgetExceeded(
        notificationId: alert.category.hashCode,
        category: alert.category,
        spent: alert.spent,
        limit: alert.limit,
        currencySymbol: alert.currencySymbol,
      );
    }

    return alert;
  }
}
