import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/models/budget_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/budget_provider.dart';
import 'package:expense_tracker/providers/transaction_provider.dart';
import 'package:expense_tracker/screens/auth/auth_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransactionNotifier extends TransactionNotifier {
  @override
  List<TransactionModel> build() => const [];
}

class _FakeBudgetNotifier extends BudgetNotifier {
  @override
  List<BudgetModel> build() => const [];
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Shows AuthScreen when signed out and opens app in Guest Mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsProvider.overrideWith(_FakeTransactionNotifier.new),
          budgetsProvider.overrideWith(_FakeBudgetNotifier.new),
        ],
        child: const SmartExpenseApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Smart Expense Tracker'), findsOneWidget);
    expect(find.text('Continue as Guest (Local Demo)'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue as Guest (Local Demo)'));
    await tester.tap(find.text('Continue as Guest (Local Demo)'));
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigation), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('Settings tab renders cleanly in both Dark and Light Mode', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'guest_mode_enabled': true});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionsProvider.overrideWith(_FakeTransactionNotifier.new),
          budgetsProvider.overrideWith(_FakeBudgetNotifier.new),
        ],
        child: const SmartExpenseApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(MainNavigation), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Dark Mode'), findsOneWidget);
    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();

    // Verify no framework exceptions occurred when toggling Light Mode.
    expect(tester.takeException(), isNull);
  });
}
