class BudgetModel {
  final String id;
  final String category;
  final double amount;
  final int month;
  final int year;

  const BudgetModel({
    required this.id,
    required this.category,
    required this.amount,
    required this.month,
    required this.year,
  });

  /// Deterministic key ensuring one budget per category per month/year.
  String get compositeKey => buildCompositeKey(
        category: category,
        month: month,
        year: year,
      );

  static String buildCompositeKey({
    required String category,
    required int month,
    required int year,
  }) {
    final sanitized = category.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return '${year}_${month.toString().padLeft(2, '0')}_$sanitized';
  }

  BudgetModel copyWith({
    String? id,
    String? category,
    double? amount,
    int? month,
    int? year,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'amount': amount,
      'month': month,
      'year': year,
    };
  }

  factory BudgetModel.fromMap(String id, Map<String, dynamic> map) {
    return BudgetModel(
      id: id,
      category: (map['category'] as String?) ?? 'Other',
      amount: ((map['amount'] as num?) ?? 0).toDouble(),
      month: ((map['month'] as num?) ?? DateTime.now().month).toInt(),
      year: ((map['year'] as num?) ?? DateTime.now().year).toInt(),
    );
  }
}
