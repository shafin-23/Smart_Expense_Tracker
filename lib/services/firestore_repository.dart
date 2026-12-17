import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';

class FirestoreRepository {
  FirestoreRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _transactionsCol(String uid) =>
      _userDoc(uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> _budgetsCol(String uid) =>
      _userDoc(uid).collection('budgets');

  // --- User Profile & Preferences ---

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _userDoc(uid).get();
    return doc.data();
  }

  Future<void> upsertUserProfile({
    required String uid,
    required String name,
    String? email,
    String? phone,
    String? currency,
  }) async {
    final data = <String, dynamic>{
      'name': name,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (email != null) data['email'] = email;
    if (phone != null) data['phone'] = phone;
    if (currency != null) data['currency'] = currency;

    final existing = await _userDoc(uid).get();
    if (!existing.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
      data['currency'] = currency ?? 'BDT (৳)';
    }

    await _userDoc(uid).set(data, SetOptions(merge: true));
  }

  Future<void> updateUserPreferences({
    required String uid,
    String? name,
    String? currency,
  }) async {
    final data = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (name != null) data['name'] = name;
    if (currency != null) data['currency'] = currency;

    await _userDoc(uid).set(data, SetOptions(merge: true));
  }

  // --- Transactions ---

  Stream<List<TransactionModel>> watchTransactions(String uid) {
    return _transactionsCol(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => TransactionModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<String> addTransaction(String uid, TransactionModel transaction) async {
    final docRef = await _transactionsCol(uid).add({
      ...transaction.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> updateTransaction(
    String uid,
    TransactionModel transaction,
  ) async {
    await _transactionsCol(uid).doc(transaction.id).set(
      {
        ...transaction.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> deleteTransaction(String uid, String id) async {
    await _transactionsCol(uid).doc(id).delete();
  }

  // --- Budgets ---

  Stream<List<BudgetModel>> watchBudgets(String uid) {
    return _budgetsCol(uid).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => BudgetModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> upsertBudget(String uid, BudgetModel budget) async {
    final docId = budget.compositeKey;
    await _budgetsCol(uid).doc(docId).set(
      {
        ...budget.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> deleteBudget(String uid, String id) async {
    await _budgetsCol(uid).doc(id).delete();
  }
}
