class TransactionModel {
  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime date;
  final bool isIncome;
  final String? note;

  const TransactionModel({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    required this.isIncome,
    this.note,
  });

  TransactionModel copyWith({
    String? id,
    String? title,
    String? category,
    double? amount,
    DateTime? date,
    bool? isIncome,
    String? note,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      isIncome: isIncome ?? this.isIncome,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'amount': amount,
      'date': date.millisecondsSinceEpoch,
      'type': isIncome ? 'income' : 'expense',
      'note': note,
    };
  }

  factory TransactionModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['date'];
    DateTime parsedDate;
    if (rawDate is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(rawDate);
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else if (rawDate != null && rawDate.toDate is Function) {
      // Handles Firestore Timestamp without coupling model directly to cloud_firestore
      parsedDate = (rawDate.toDate() as DateTime);
    } else {
      parsedDate = DateTime.now();
    }

    return TransactionModel(
      id: id,
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Other',
      amount: ((map['amount'] as num?) ?? 0).toDouble(),
      date: parsedDate,
      isIncome: (map['type'] as String?) == 'income',
      note: map['note'] as String?,
    );
  }
}
