import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart' as db;
import '../core/providers/database_provider.dart';
import '../models/budget_model.dart';
import '../services/firestore_repository.dart';
import '../services/web_local_storage.dart';
import 'auth_provider.dart';

final budgetsProvider = NotifierProvider<BudgetNotifier, List<BudgetModel>>(
  BudgetNotifier.new,
);

class BudgetNotifier extends Notifier<List<BudgetModel>> {
  StreamSubscription<List<BudgetModel>>? _cloudSub;
  StreamSubscription<List<db.Budget>>? _localSub;

  @override
  List<BudgetModel> build() {
    final authState = ref.watch(authProvider);

    ref.onDispose(() {
      _cloudSub?.cancel();
      _localSub?.cancel();
    });

    if (authState.isCloudUser) {
      final repo = FirestoreRepository();
      _cloudSub = repo.watchBudgets(authState.user!.uid).listen(
        (budgets) => state = budgets,
        onError: (error) => debugPrint('Cloud budget stream error: $error'),
      );
      return [];
    }

    if (authState.status == AuthStatus.guest) {
      if (kIsWeb) {
        Future.microtask(() async {
          state = await WebLocalStorage.loadBudgets();
        });
        return [];
      }

      final dao = ref.watch(budgetDaoProvider);
      _localSub = dao.watchBudgets().listen(
        (budgets) => state = budgets.map(_toModel).toList(),
        onError: (error) => debugPrint('Local budget stream error: $error'),
      );
      return [];
    }

    return [];
  }

  BudgetModel _toModel(db.Budget budget) {
    return BudgetModel(
      id: budget.id.toString(),
      category: budget.category,
      amount: budget.amount,
      month: budget.month,
      year: budget.year,
    );
  }

  Future<void> addBudget({
    required String category,
    required double amount,
    required int month,
    required int year,
  }) async {
    final trimmedCategory = category.trim();
    if (trimmedCategory.isEmpty) {
      throw ArgumentError('Category cannot be empty');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Budget amount must be greater than zero');
    }

    final authState = ref.read(authProvider);
    final budget = BudgetModel(
      id: BudgetModel.buildCompositeKey(
        category: trimmedCategory,
        month: month,
        year: year,
      ),
      category: trimmedCategory,
      amount: amount,
      month: month,
      year: year,
    );

    if (authState.isCloudUser) {
      await FirestoreRepository().upsertBudget(authState.user!.uid, budget);
      return;
    }

    if (kIsWeb) {
      final updated = [
        ...state.where((item) => item.compositeKey != budget.compositeKey),
        budget,
      ];
      state = updated;
      await WebLocalStorage.saveBudgets(updated);
      return;
    }

    final dao = ref.read(budgetDaoProvider);
    await dao.addBudget(
      db.BudgetsCompanion.insert(
        category: trimmedCategory,
        amount: amount,
        month: month,
        year: year,
      ),
    );
  }

  Future<void> deleteBudget(String id) async {
    final authState = ref.read(authProvider);

    if (authState.isCloudUser) {
      await FirestoreRepository().deleteBudget(authState.user!.uid, id);
      return;
    }

    if (kIsWeb) {
      final updated = state.where((item) => item.id != id).toList();
      state = updated;
      await WebLocalStorage.saveBudgets(updated);
      return;
    }

    final localId = int.tryParse(id);
    if (localId == null) return;

    final dao = ref.read(budgetDaoProvider);
    await dao.deleteBudget(localId);
  }
}
