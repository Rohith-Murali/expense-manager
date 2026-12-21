import 'package:expense_manager/screens/accounts_screen.dart';
import 'package:expense_manager/models/account_type.dart';
import 'package:expense_manager/services/account_service.dart';
import 'package:expense_manager/services/dashboard_service.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('accounts list opens the selected account details', (
    tester,
  ) async {
    DashboardAccount? selectedAccount;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AccountsScreen(
            onAccountSelected: (account) => selectedAccount = account,
            onBack: () {},
            loadAccounts: () async => const [
              ManagedAccount(
                id: 'account-1',
                name: 'Everyday account',
                type: 'BANK',
                balance: 1234,
                openingBalance: 500,
                currency: 'INR',
                color: '#14B8A6',
                description: '',
                icon: 'bank',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Everyday account'), findsOneWidget);
    expect(find.text('INR'), findsNothing);
    expect(find.text('₹1,234'), findsNWidgets(2));
    expect(find.byTooltip('Refresh accounts'), findsNothing);
    final card = find
        .ancestor(
          of: find.text('Everyday account'),
          matching: find.byType(InkWell),
        )
        .first;
    expect(tester.getSize(card).height, lessThan(75));

    await tester.tap(find.text('Everyday account'));
    expect(selectedAccount?.id, 'account-1');
    expect(selectedAccount?.balance, 1234);
  });

  testWidgets('add account button opens the account form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: AccountsScreen(
            onAccountSelected: (_) {},
            onBack: () {},
            loadAccounts: () async => const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add New Account'));
    await tester.pumpAndSettle();

    expect(find.text('Add New Account'), findsOneWidget);
    expect(find.text('Account Name *'), findsOneWidget);
    expect(find.text('Starting Balance'), findsOneWidget);
    expect(find.text('Currency'), findsOneWidget);
    expect(find.text('Account Color'), findsOneWidget);
    expect(find.text('Description (Optional)'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<AccountType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Credit Card').last);
    await tester.pumpAndSettle();
    expect(find.text('Credit Limit'), findsOneWidget);
    expect(find.text('Close Day'), findsOneWidget);
    expect(find.text('Due Days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back returns to dashboard and deleted account is removed', (
    tester,
  ) async {
    var backPressed = false;
    var loadCount = 0;
    final accounts = <ManagedAccount>[
      const ManagedAccount(
        id: 'account-1',
        name: 'Everyday account',
        type: 'BANK',
        balance: 1234,
        openingBalance: 500,
        currency: 'INR',
        color: '#14B8A6',
        description: '',
        icon: 'bank',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AccountsScreen(
            onAccountSelected: (_) {},
            onBack: () => backPressed = true,
            loadAccounts: () async {
              loadCount++;
              return List.of(accounts);
            },
            deleteAccount: (id) async {
              accounts.removeWhere((account) => account.id == id);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back to dashboard'));
    expect(backPressed, isTrue);
    expect(tester.getSize(find.byTooltip('Edit Everyday account')).width, 28);

    await tester.tap(find.byTooltip('Delete Everyday account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(loadCount, 2);
    expect(find.text('Everyday account'), findsNothing);
    expect(find.text('No accounts yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('negative account balance uses the expense color', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AccountsScreen(
            onAccountSelected: (_) {},
            onBack: () {},
            loadAccounts: () async => const [
              ManagedAccount(
                id: 'account-negative',
                name: 'Overdrawn account',
                type: 'BANK',
                balance: -1234,
                openingBalance: 0,
                currency: 'INR',
                color: '#14B8A6',
                description: '',
                icon: 'bank',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final balance = tester.widget<Text>(find.text('-₹1,234').last);
    expect(balance.style?.color, AppTheme.lightExpense);
  });
}
