import 'package:material_ui/material_ui.dart';

class AppCategories {
  AppCategories._();

  static const List<String> expenseCategories = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Education',
    'Health',
    'Entertainment',
    'Other',
  ];

  static const List<String> incomeCategories = [
    'Salary',
    'Freelancing',
    'Business',
    'Investment',
    'Gift',
    'Other',
  ];

  static const List<String> allFilterCategories = [
    'All',
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Education',
    'Health',
    'Entertainment',
    'Salary',
    'Freelancing',
    'Business',
    'Investment',
    'Gift',
    'Other',
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant_rounded;
      case 'Transport':
        return Icons.directions_car_rounded;
      case 'Shopping':
        return Icons.shopping_bag_rounded;
      case 'Bills':
        return Icons.receipt_long_rounded;
      case 'Education':
        return Icons.school_rounded;
      case 'Health':
        return Icons.medical_services_rounded;
      case 'Entertainment':
        return Icons.movie_rounded;
      case 'Salary':
        return Icons.payments_rounded;
      case 'Freelancing':
        return Icons.laptop_mac_rounded;
      case 'Business':
        return Icons.storefront_rounded;
      case 'Investment':
        return Icons.trending_up_rounded;
      case 'Gift':
        return Icons.card_giftcard_rounded;
      case 'Income':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  static Color colorFor(String category) {
    switch (category) {
      case 'Food':
        return const Color(0xFFF59E0B);
      case 'Transport':
        return const Color(0xFF06B6D4);
      case 'Shopping':
        return const Color(0xFFEC4899);
      case 'Bills':
        return const Color(0xFFF43F5E);
      case 'Education':
        return const Color(0xFF6366F1);
      case 'Health':
        return const Color(0xFFEF4444);
      case 'Entertainment':
        return const Color(0xFF8B5CF6);
      case 'Salary':
        return const Color(0xFF10B981);
      case 'Freelancing':
        return const Color(0xFF14B8A6);
      case 'Business':
        return const Color(0xFF3B82F6);
      case 'Investment':
        return const Color(0xFF22C55E);
      case 'Gift':
        return const Color(0xFFA855F7);
      default:
        return const Color(0xFF64748B);
    }
  }
}
