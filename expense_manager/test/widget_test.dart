import 'package:expense_manager/screens/auth_screen.dart';
import 'package:expense_manager/screens/all_transactions_screen.dart';
import 'package:expense_manager/screens/account_details_screen.dart';
import 'package:expense_manager/screens/dashboard_screen.dart';
import 'package:expense_manager/screens/manage_categories_screen.dart';
import 'package:expense_manager/screens/transaction_detail_screen.dart';
import 'package:expense_manager/core/icons/app_icons.dart';
import 'package:expense_manager/services/auth_service.dart';
import 'package:expense_manager/services/budget_service.dart';
import 'package:expense_manager/services/category_service.dart';
import 'package:expense_manager/services/dashboard_service.dart';
import 'package:expense_manager/services/transaction_detail_service.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:expense_manager/widgets/app_layout.dart';
import 'package:expense_manager/widgets/transaction_card.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en_IN');
  });

  test('unwraps nested API response data', () {
    final accounts = [
      {'_id': 'account-1', 'name': 'Everyday account'},
    ];

    expect(
      unwrapApiResponseData({
        'data': accounts,
        'meta': {'count': 1},
      }),
      same(accounts),
    );
    expect(unwrapApiResponseData(accounts), same(accounts));
  });

  testWidgets('login validates required fields before making a request', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthScreen(onAuthenticated: (_) {}, onToggleTheme: () {}),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('user can switch from login to registration', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthScreen(onAuthenticated: (_) {}, onToggleTheme: () {}),
      ),
    );

    await tester.ensureVisible(find.text('Create one now'));
    await tester.tap(find.text('Create one now'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Create Account'), findsOneWidget);
    expect(find.byKey(const ValueKey('name-field')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('confirm-password-field')),
      findsOneWidget,
    );
  });

  testWidgets('auth forms fit narrow mobile screens in both themes', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 700));

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: AuthScreen(
            key: ValueKey(theme.brightness),
            onAuthenticated: (_) {},
            onToggleTheme: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Create one now'));
      await tester.tap(find.text('Create one now'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'dashboard shows loaded account totals and navigates to accounts',
    (tester) async {
      String? selectedSection;
      DashboardAccount? selectedAccount;
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DashboardScreen(
              userName: 'Taylor',
              onNavigate: (section) => selectedSection = section,
              onAccountSelected: (account) => selectedAccount = account,
              loadOverview: () async => DashboardOverview(
                totalBalance: 12450,
                monthlyIncome: 3000,
                monthlyExpenses: 850,
                monthlyBudget: 0,
                accounts: [
                  DashboardAccount(
                    id: 'account-1',
                    name: 'Everyday account',
                    type: 'BANK',
                    balance: 12450,
                  ),
                ],
                obligations: [
                  DashboardObligation(
                    title: 'SBI Credit Card card payment',
                    subtitle: 'Due 27 Jan 2027',
                    amount: 2304,
                    dueDate: DateTime(2027, 1, 27),
                  ),
                  DashboardObligation(
                    title: 'HDFC Credit Card card payment',
                    subtitle: 'Due 29 Jan 2027',
                    amount: 1800,
                    dueDate: DateTime(2027, 1, 29),
                  ),
                ],
                totalSaved: 142560,
                bucketCount: 1,
                goalCount: 1,
                completedGoals: 0,
                buckets: [],
                goals: [
                  SavingsGoalSummary(
                    name: 'Emergency fund',
                    currentAmount: 142560,
                    targetAmount: 400000,
                    progressPercent: 36,
                  ),
                ],
                warnings: [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.textContaining('Taylor'), findsOneWidget);
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.textContaining('Total Income'), findsOneWidget);
      expect(find.textContaining('Total Expense'), findsOneWidget);
      expect(find.text('Upcoming Obligations'), findsOneWidget);
      expect(find.text('SBI Credit Card'), findsOneWidget);
      expect(find.text('₹2,304.00'), findsOneWidget);
      expect(find.text('of ₹4,00,000 goal'), findsOneWidget);
      expect(find.text('36%'), findsOneWidget);
      await tester.tap(find.byTooltip('Hide balance'));
      await tester.pumpAndSettle();
      expect(find.text('••••••'), findsOneWidget);
      await tester.tap(find.byTooltip('Show balance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage Accounts'));
      expect(selectedSection, 'Accounts');
      final dashboardList = find.descendant(
        of: find.byType(DashboardScreen),
        matching: find.byType(ListView),
      );
      await tester.drag(dashboardList.first, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.text('Everyday account'), findsOneWidget);
      expect(find.text('View all'), findsNothing);
      final accountCard = find
          .ancestor(
            of: find.text('Everyday account'),
            matching: find.byType(InkWell),
          )
          .first;
      expect(tester.getSize(accountCard).height, lessThan(100));
      final accountName = find.descendant(
        of: accountCard,
        matching: find.text('Everyday account'),
      );
      final accountBalance = find.descendant(
        of: accountCard,
        matching: find.text('₹12,450'),
      );
      expect(accountBalance, findsOneWidget);
      expect(
        (tester.getRect(accountCard).right -
                8 -
                tester.getRect(accountBalance).right)
            .abs(),
        lessThanOrEqualTo(2),
      );
      expect(
        find.descendant(
          of: accountCard,
          matching: find.text('Current balance'),
        ),
        findsNothing,
      );
      expect(
        (tester.getRect(accountName).center.dy -
                tester.getRect(accountBalance).center.dy)
            .abs(),
        lessThanOrEqualTo(2),
      );
      expect(
        find.descendant(
          of: accountCard,
          matching: find.byIcon(Icons.arrow_forward_rounded),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Everyday account'));
      expect(selectedAccount?.id, 'account-1');

      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('all transactions shows the app topbar and navbar', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    var returnedToAccount = false;
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppLayout(
          userName: 'Test User',
          userEmail: 'test@example.com',
          selectedSection: 'Transactions',
          onSectionSelected: (_) {},
          onLogout: () {},
          onToggleTheme: () {},
          child: AllTransactionsScreen(
            account: account,
            loadTransactions: (_) async => [],
            onBack: () => returnedToAccount = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Open navigation'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('All Transactions'), findsOneWidget);
    expect(
      tester.getSize(find.byTooltip('Back to account')),
      const Size(36, 36),
    );
    await tester.tap(find.byTooltip('Back to account'));
    expect(returnedToAccount, isTrue);
  });

  testWidgets('transaction details retain the app topbar and navbar', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );
    final transaction = AccountTransaction(
      id: 'transaction-1',
      type: 'expense',
      amount: 35,
      date: DateTime(2026, 12, 20),
      description: 'Lunch',
      category: 'Food',
      categoryIcon: 'food',
      categoryColor: '#E91E63',
      paymentType: 'UPI',
      paymentTypeIcon: 'mobile',
      paymentTypeColor: '#673AB7',
      balanceAfter: 965,
    );
    Widget appShell(Widget child) => AppLayout(
      userName: 'Test User',
      userEmail: 'test@example.com',
      selectedSection: 'Transactions',
      onSectionSelected: (_) {},
      onLogout: () {},
      onToggleTheme: () {},
      child: child,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: appShell(
          AllTransactionsScreen(
            account: account,
            loadTransactions: (_) async => [transaction],
            transactionRepository: _FakeTransactionDetailRepository(),
            appLayoutBuilder: appShell,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Icon>(find.byIcon(AppIcons.iconData('food'))).color,
      const Color(0xFFE91E63),
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byTooltip('UPI'),
              matching: find.byIcon(AppIcons.iconData('mobile')),
            ),
          )
          .color,
      const Color(0xFF673AB7),
    );
    await tester.tap(find.byType(TransactionCard).first);
    await tester.pumpAndSettle();

    expect(find.text('Transaction Details'), findsOneWidget);
    expect(find.byTooltip('Open navigation'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('All Transactions'), findsOneWidget);
  });

  testWidgets('account details page shows selected account transactions', (
    tester,
  ) async {
    String? selectedSection;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 760));
    final loadedRanges = <DateTimeRange>[];
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Long Everyday account name',
      type: 'BANK',
      balance: 1234567890,
      monthlyIncome: 5000,
      monthlyExpenses: 2000,
      monthlyBudget: 5000,
    );
    final transaction = AccountTransaction(
      id: 'transaction-1',
      type: 'expense',
      amount: 520,
      date: DateTime.now(),
      description: 'Lunch at Zaatar with family after a long afternoon walk',
      category: 'Food & Dining',
      categoryIcon: 'food',
      categoryColor: '#E91E63',
      subcategory: 'Restaurants and dining out',
      paymentType: 'Credit Card',
      paymentTypeIcon: 'card',
      paymentTypeColor: '#673AB7',
      balanceAfter: 123456,
    );

    Widget buildScreen(ThemeData theme) => MaterialApp(
      theme: theme,
      home: Scaffold(
        body: AccountDetailsScreen(
          account: account,
          onBack: () {},
          onNavigate: (section) => selectedSection = section,
          loadTransactions:
              (accountId, {DateTime? startDate, DateTime? endDate}) async {
                expect(accountId, 'account-1');
                expect(startDate, isNotNull);
                expect(endDate, isNotNull);
                loadedRanges.add(
                  DateTimeRange(start: startDate!, end: endDate!),
                );
                return [transaction];
              },
          loadSummary:
              (accountId, {required startDate, required endDate}) async {
                expect(accountId, 'account-1');
                expect(startDate.isBefore(endDate), isTrue);
                return const AccountTransactionSummary(
                  income: 62000,
                  expenses: 28430,
                  transferIn: 2000,
                  transferOut: 3000,
                  repaymentsReceived: 3200,
                  creditCardExpenses: 9740,
                );
              },
          loadBudgetSnapshot: (loadedAccount, period) async {
            expect(loadedAccount.id, 'account-1');
            expect(period.day, 1);
            return const BudgetSnapshot(
              monthlyAmount: 5000,
              categories: [
                BudgetCategory(
                  id: 'food',
                  name: 'Food',
                  icon: 'food',
                  color: '#00A090',
                  amount: 5000,
                  spent: 2000,
                  budgetId: 'food-budget',
                  subcategories: [],
                ),
              ],
            );
          },
          loadCreditCardCycleSpending: (accountId) async {
            expect(accountId, account.id);
            return CreditCardCycleSpending(
              expenses: [
                CreditCardCycleExpense(
                  accountId: 'credit-card-1',
                  name: 'Simply Save',
                  cycleStartDate: DateTime.utc(2026, 12, 8),
                  cycleEndDate: DateTime.utc(2027, 1, 7),
                  amount: 450,
                ),
              ],
              warnings: const [],
            );
          },
          loadAccountBalance: (_) async => account.balance,
          transactionRepository: _FakeTransactionDetailRepository(),
        ),
      ),
    );

    await tester.pumpWidget(buildScreen(AppTheme.light));
    await tester.pumpAndSettle();

    expect(find.text('Long Everyday account name'), findsOneWidget);
    expect(
      tester.getSize(find.byTooltip('Back to dashboard')),
      const Size(36, 36),
    );
    expect(find.text('Current balance'), findsOneWidget);
    expect(find.text('₹1,23,45,67,890.00'), findsOneWidget);
    expect(find.text('Period Summary'), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Repayments received'), findsOneWidget);
    expect(find.text('Credit card expenses'), findsOneWidget);
    expect(find.text('Credit Card Cycle Spending'), findsOneWidget);
    expect(find.text('Simply Save'), findsOneWidget);
    expect(find.text('8 Dec 2026 – 7 Jan 2027'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Recent transactions'), findsOneWidget);
    final quickAddButton = find.byTooltip('Quick add transaction');
    expect(quickAddButton, findsOneWidget);
    final quickAddRect = tester.getRect(quickAddButton);
    expect(quickAddRect.right, greaterThan(280));
    expect(quickAddRect.bottom, greaterThan(700));
    await tester.tap(quickAddButton);
    await tester.pumpAndSettle();
    expect(find.text('New Transaction'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calculate_outlined));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      '0',
    );
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('₹62,000.00'), findsOneWidget);
    expect(find.text('₹28,430.00'), findsOneWidget);
    expect(find.text('₹5,000.00'), findsNWidgets(2));
    expect(find.text('₹2,000.00'), findsOneWidget);
    expect(find.text('₹3,000.00'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('₹3,200.00')).style?.color,
      AppTheme.lightRepayment,
    );
    expect(
      tester.widget<Text>(find.text('₹9,740.00')).style?.color,
      AppTheme.lightCreditCardExpense,
    );
    expect(
      find.text(DateFormat('MMMM yyyy', 'en_IN').format(DateTime.now())),
      findsOneWidget,
    );
    expect(find.text('Monthly'), findsOneWidget);
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('Period Summary'), findsOneWidget);
    expect(find.text('Income this week'), findsNothing);
    expect(loadedRanges.last.start.weekday, DateTime.monday);
    expect(loadedRanges.last.end.difference(loadedRanges.last.start).inDays, 6);
    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    expect(find.text('${DateTime.now().year}'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Lunch at Zaatar with family after a long afternoon walk'),
    );
    await tester.ensureVisible(find.byIcon(AppIcons.iconData('food')));
    expect(find.byIcon(AppIcons.iconData('food')), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(AppIcons.iconData('food'))).color,
      const Color(0xFFE91E63),
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byTooltip('Credit Card'),
              matching: find.byIcon(AppIcons.iconData('card')),
            ),
          )
          .color,
      const Color(0xFF673AB7),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('Restaurants'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Credit Card'), findsOneWidget);
    expect(find.text('Dec 10'), findsNothing);
    expect(
      tester.widget<Text>(find.textContaining('Bal:')).data,
      contains('1,23,456'),
    );

    final transactionDescription = find.text(
      'Lunch at Zaatar with family after a long afternoon walk',
    );
    await tester.ensureVisible(transactionDescription);
    await tester.pumpAndSettle();
    await tester.tap(transactionDescription);
    await tester.pumpAndSettle();
    expect(find.text('Transaction Details'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Show all'));
    await tester.tap(find.text('Show all'));
    expect(selectedSection, 'Transactions');

    await tester.ensureVisible(find.text('Analytics'));
    await tester.tap(find.text('Analytics'));
    expect(selectedSection, 'Reports');
    await tester.ensureVisible(find.text('Budget').last);
    await tester.tap(find.text('Budget').last);
    expect(selectedSection, 'Budgets');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(buildScreen(AppTheme.dark));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Lunch at Zaatar with family after a long afternoon walk'),
    );
    expect(find.text('Credit Card'), findsNothing);
    expect(find.byTooltip('Credit Card'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('₹3,200.00')).style?.color,
      AppTheme.repayment,
    );
    expect(
      tester.widget<Text>(find.text('₹9,740.00')).style?.color,
      AppTheme.creditCardExpense,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('creating a transaction refreshes account and card summaries', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );
    final repository = _FakeTransactionDetailRepository();
    var transactionLoads = 0;
    var summaryLoads = 0;
    var budgetLoads = 0;
    var cardCycleLoads = 0;
    var balanceLoads = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AccountDetailsScreen(
            account: account,
            onBack: () {},
            onNavigate: (_) {},
            transactionRepository: repository,
            loadTransactions:
                (_, {DateTime? startDate, DateTime? endDate}) async {
                  transactionLoads++;
                  return [];
                },
            loadSummary: (_, {required startDate, required endDate}) async {
              summaryLoads++;
              return const AccountTransactionSummary(income: 0, expenses: 50);
            },
            loadBudgetSnapshot: (_, _) async {
              budgetLoads++;
              return const BudgetSnapshot(monthlyAmount: 0, categories: []);
            },
            loadCreditCardCycleSpending: (accountId) async {
              expect(accountId, account.id);
              cardCycleLoads++;
              return CreditCardCycleSpending(
                expenses: [
                  CreditCardCycleExpense(
                    accountId: 'credit-card-1',
                    name: 'Everyday Card',
                    cycleStartDate: DateTime(2026, 12, 1),
                    cycleEndDate: DateTime(2026, 12, 31),
                    amount: cardCycleLoads == 1 ? 450 : 500,
                  ),
                ],
                warnings: const [],
              );
            },
            loadAccountBalance: (_) async {
              balanceLoads++;
              return balanceLoads == 1 ? 1000 : 950;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Quick add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose payment type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPI'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calculate_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '50');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create transaction'));
    await tester.tap(find.text('Create transaction'));
    await tester.pumpAndSettle();

    expect(repository.createdTransaction, isNotNull);
    expect(transactionLoads, 2);
    expect(summaryLoads, 2);
    expect(budgetLoads, 2);
    expect(cardCycleLoads, 2);
    expect(balanceLoads, 2);
    expect(find.text('₹950.00'), findsOneWidget);
    expect(find.text('₹500.00'), findsOneWidget);
  });

  testWidgets('all transactions search and filters apply to loaded rows', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );
    final transactions = [
      AccountTransaction(
        id: 'food',
        type: 'expense',
        amount: 25,
        date: DateTime(2025, 1, 2, 10),
        description: 'Lunch',
        category: 'Food',
        subcategory: 'Dining',
        paymentType: 'UPI',
        balanceAfter: 975,
      ),
      AccountTransaction(
        id: 'income',
        type: 'income',
        amount: 200,
        date: DateTime(2025, 1, 2, 9),
        description: 'Salary',
        category: 'Salary',
        paymentType: 'Bank transfer',
        balanceAfter: 1200,
      ),
      AccountTransaction(
        id: 'transfer',
        type: 'transfer-in',
        amount: 75,
        date: DateTime(2025, 1, 1),
        description: 'Transfer in',
        category: 'Transfer',
        paymentType: 'Bank transfer',
        balanceAfter: 1275,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AllTransactionsScreen(
          account: account,
          loadTransactions: (accountId) async {
            expect(accountId, account.id);
            return transactions;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final transactionsSearch = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Search transactions',
    );
    expect(tester.getSize(transactionsSearch).height, lessThan(56));
    expect(find.text('3 transactions found'), findsOneWidget);
    expect(find.text('January 2025'), findsOneWidget);
    expect(find.text('Thursday, 2 Jan 2025'), findsOneWidget);
    expect(find.text('Wednesday, 1 Jan 2025'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
    expect(
      tester.widget<TransactionCard>(find.byType(TransactionCard).first).dense,
      isTrue,
    );
    final amountFinder = find.byWidgetPredicate(
      (widget) => widget is Text && (widget.data?.contains('₹200.00') ?? false),
    );
    expect(tester.widget<Text>(amountFinder).style?.fontSize, 12);
    expect(
      tester
          .widget<TransactionCard>(find.byType(TransactionCard).first)
          .transaction
          .id,
      'food',
    );

    await tester.enterText(find.byType(TextField).first, 'salary');
    await tester.pumpAndSettle();
    expect(find.text('1 transactions found'), findsOneWidget);
    expect(find.text('Salary'), findsWidgets);
    expect(find.text('Lunch'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Highest amount').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TransactionCard>(find.byType(TransactionCard).first)
          .transaction
          .id,
      'income',
    );

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Filter transactions'), findsOneWidget);
    expect(
      find.byType(DropdownButtonFormField<String>),
      findsAtLeastNWidgets(2),
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expense').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apply filters'));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(find.text('1 transactions found'), findsOneWidget);
    expect(
      tester
          .widget<TransactionCard>(find.byType(TransactionCard).first)
          .transaction
          .id,
      'food',
    );
  });

  testWidgets('manage categories adds a subcategory under its category', (
    tester,
  ) async {
    final category = ManagedCategory(
      id: 'category-1',
      name: 'Food',
      type: 'expense',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ManageCategoriesScreen(
            accountId: 'account-1',
            accountName: 'Everyday account',
            onBack: () {},
            loadCategories: (_, _) async => [category],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final addButton = find.byTooltip('Add subcategory to Food');
    expect(addButton, findsOneWidget);
    expect(tester.getSize(addButton).width, lessThanOrEqualTo(32));
    expect(tester.getSize(addButton).height, lessThanOrEqualTo(32));
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Add Subcategory'), findsWidgets);
    expect(find.text('Category: Food'), findsOneWidget);
  });

  testWidgets('new transaction descriptions suggest and copy prior models', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final repository = _FakeTransactionDetailRepository()
      ..suggestionTransactions = [
        {
          '_id': 'previous-transaction',
          'type': 'expense',
          'date': DateTime(2026, 12, 20).toIso8601String(),
          'description': 'Coffee with friends',
          'categoryId': {'_id': 'category-1', 'name': 'Food'},
          'subcategoryId': {'_id': 'subcategory-1', 'name': 'Restaurant'},
          'paymentTypeId': {'_id': 'payment-1', 'name': 'UPI'},
        },
      ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: TransactionDetailScreen.newTransaction(
          accountId: 'account-1',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final descriptionField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Enter description',
    );
    await tester.enterText(descriptionField, 'coffee');
    await tester.pumpAndSettle();

    expect(find.text('Coffee with friends'), findsOneWidget);
    await tester.tap(find.text('Coffee with friends'));
    await tester.pumpAndSettle();

    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Restaurant'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(
      tester.widget<TextField>(descriptionField).controller!.text,
      'Coffee with friends',
    );
  });

  testWidgets('transaction details open in edit mode with a calculator', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );
    final transaction = AccountTransaction(
      id: 'transaction-1',
      type: 'expense',
      amount: 42.5,
      date: DateTime(2026, 12, 20, 12),
      description: 'Dinner',
      category: 'Food',
      categoryIcon: 'food',
      subcategory: 'Restaurant',
      paymentType: 'UPI',
      paymentTypeIcon: 'mobile',
      balanceAfter: 957.5,
    );
    final repository = _FakeTransactionDetailRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AllTransactionsScreen(
          account: account,
          loadTransactions: (_) async => [transaction],
          transactionRepository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TransactionCard).first);
    await tester.pumpAndSettle();

    expect(find.text('Transaction Details'), findsOneWidget);
    final transactionBackButton = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Back',
    );
    expect(tester.getSize(transactionBackButton), const Size(32, 32));
    expect(find.text('Food'), findsWidgets);
    expect(find.text('Restaurant'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(find.text('Dinner'), findsWidgets);
    expect(find.text('Edit Transaction'), findsNothing);
    final deleteButton = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton && widget.tooltip == 'Delete transaction',
    );
    expect(deleteButton, findsOneWidget);
    expect(
      tester.widget<IconButton>(deleteButton).color,
      AppTheme.lightExpense,
    );
    final saveRect = tester.getRect(
      find.widgetWithText(FilledButton, 'Save changes'),
    );
    final cancelRect = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Cancel'),
    );
    expect(saveRect.top, cancelRect.top);
    expect(saveRect.right, lessThan(cancelRect.left));
    expect(saveRect.height, lessThan(48));

    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(find.text('Delete transaction?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Food').first);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Category'), findsWidgets);
    expect(find.text('Subcategory'), findsWidgets);
    expect(find.text('Payment type'), findsWidgets);

    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(find.text('Add category'), findsOneWidget);
    await tester.tap(find.text('Add category'));
    await tester.pumpAndSettle();
    expect(find.text('Add Category'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restaurant'));
    await tester.pumpAndSettle();
    expect(find.text('Add subcategory'), findsOneWidget);
    await tester.tap(find.text('Add subcategory'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(FilledButton, 'Add Subcategory'),
      findsOneWidget,
    );
    expect(find.text('Category: Food'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('UPI').last);
    await tester.pumpAndSettle();
    expect(find.text('Add payment type'), findsOneWidget);
    await tester.tap(find.text('Add payment type'));
    await tester.pumpAndSettle();
    expect(find.text('Add Payment Type'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calculate_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Calculate amount'), findsOneWidget);
    final calculatorInput = find.byType(TextField).last;
    expect(tester.widget<TextField>(calculatorInput).readOnly, isFalse);
    expect(tester.widget<TextField>(calculatorInput).controller!.text, '42.5');
    await tester.enterText(calculatorInput, '20+');
    for (final key in ['2', '3', '=']) {
      await tester.tap(find.text(key));
    }
    expect(tester.widget<TextField>(calculatorInput).controller!.text, '43');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calculate_outlined));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      '43',
    );
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repository.updatedTransaction?['amount'], 43.0);
    expect(repository.updatedTransaction?['categoryId'], 'category-1');
    expect(repository.updatedTransaction?['paymentTypeId'], 'payment-1');
  });

  testWidgets('transaction type selector supports transfers and income', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Everyday account',
      type: 'BANK',
      balance: 1000,
    );
    final transaction = AccountTransaction(
      id: 'transaction-1',
      type: 'expense',
      amount: 42.5,
      date: DateTime(2026, 12, 20, 12),
      description: 'Dinner',
      category: 'Food',
      categoryIcon: 'food',
      subcategory: 'Restaurant',
      paymentType: 'UPI',
      paymentTypeIcon: 'mobile',
      balanceAfter: 957.5,
    );
    final repository = _FakeTransactionDetailRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AllTransactionsScreen(
          account: account,
          loadTransactions: (_) async => [transaction],
          transactionRepository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TransactionCard).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('To account'), findsOneWidget);
    await tester.tap(find.text('Choose destination account'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Savings account'));
    await tester.pumpAndSettle();
    expect(find.text('Savings account'), findsOneWidget);

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.text('To account'), findsNothing);
    expect(repository.loadedLookupTypes, contains('income'));
    await tester.tap(find.text('Choose category'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('Savings account'), findsOneWidget);
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repository.updatedTransaction?['type'], 'transfer');
    expect(repository.updatedTransaction?['toAccountId'], 'account-2');
  });

  testWidgets('dashboard cards fit a narrow mobile screen', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 760));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DashboardScreen(
            userName: 'Taylor',
            onNavigate: (_) {},
            loadOverview: () async => const DashboardOverview(
              totalBalance: 1234567890,
              monthlyIncome: 12345678,
              monthlyExpenses: 9876543,
              monthlyBudget: 0,
              accounts: [
                DashboardAccount(
                  id: 'account-1',
                  name: 'Long account name for narrow screens',
                  type: 'BANK',
                  balance: 1234567890,
                ),
              ],
              obligations: [
                DashboardObligation(
                  title: 'Card payment',
                  subtitle: 'Due soon',
                  amount: 12345678,
                ),
              ],
              totalSaved: 12345678,
              bucketCount: 1,
              goalCount: 1,
              completedGoals: 0,
              buckets: [
                SavingsBucketSummary(name: 'Emergency fund', balance: 12345678),
              ],
              goals: [
                SavingsGoalSummary(
                  name: 'Long-term savings goal',
                  currentAmount: 12345678,
                  targetAmount: 23456789,
                  progressPercent: 53,
                ),
              ],
              warnings: [],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dashboardList = find
        .descendant(
          of: find.byType(DashboardScreen),
          matching: find.byType(ListView),
        )
        .first;
    await tester.drag(dashboardList, const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile navigation drawer selects a section', (tester) async {
    String? selectedSection;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppLayout(
          userName: 'Taylor',
          userEmail: 'taylor@example.com',
          selectedSection: 'Dashboard',
          onSectionSelected: (section) => selectedSection = section,
          onLogout: () {},
          onToggleTheme: () {},
          child: const Center(child: Text('Dashboard content')),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();

    expect(selectedSection, 'Accounts');
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('mobile bottom navigation selects its destination', (
    tester,
  ) async {
    String? selectedSection;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: AppLayout(
          userName: 'Taylor',
          userEmail: 'taylor@example.com',
          selectedSection: 'Dashboard',
          onSectionSelected: (section) => selectedSection = section,
          onLogout: () {},
          onToggleTheme: () {},
          child: const Center(child: Text('Dashboard content')),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const ValueKey('app-topbar'))).height, 64);
    final topbarSearch = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Search transactions...',
    );
    expect(tester.getSize(topbarSearch).height, lessThan(48));
    expect(tester.getSize(topbarSearch).width, greaterThan(180));
    await tester.tap(find.byTooltip('Open profile'));
    await tester.pumpAndSettle();
    expect(find.text('Taylor'), findsWidgets);
    expect(find.text('taylor@example.com'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(selectedSection, 'Settings');

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    final bottomNavigation = find.byKey(
      const ValueKey('app-bottom-navigation'),
    );
    expect(tester.getSize(bottomNavigation).height, 64);
    final navigationIcons = tester.widgetList<Icon>(
      find.descendant(of: bottomNavigation, matching: find.byType(Icon)),
    );
    expect(navigationIcons, hasLength(5));
    expect(navigationIcons.every((icon) => icon.size == 22), isTrue);
    final navigationLabels = tester.widgetList<Text>(
      find.descendant(of: bottomNavigation, matching: find.byType(Text)),
    );
    expect(navigationLabels, hasLength(5));
    expect(
      navigationLabels.every((label) => label.style?.fontSize == 11),
      isTrue,
    );
    await tester.tap(find.text('Budgets'));
    expect(selectedSection, 'Budgets');
  });
}

class _FakeTransactionDetailRepository implements TransactionDetailRepository {
  Map<String, dynamic>? updatedTransaction;
  String? createdAccountId;
  Map<String, dynamic>? createdTransaction;
  List<Map<String, dynamic>> suggestionTransactions = [];
  final loadedLookupTypes = <String>[];

  @override
  Future<Map<String, dynamic>> loadTransaction(
    String accountId,
    String transactionId,
  ) async => {
    '_id': transactionId,
    'type': 'expense',
    'amount': 42.5,
    'date': DateTime(2026, 12, 20, 12).toIso8601String(),
    'description': 'Dinner',
    'notes': 'With friends',
    'accountId': {'_id': accountId, 'name': 'Everyday account'},
    'categoryId': {
      '_id': 'category-1',
      'name': 'Food',
      'icon': 'food',
      'color': '#14B8A6',
    },
    'subcategoryId': {'_id': 'subcategory-1', 'name': 'Restaurant'},
    'paymentTypeId': {'_id': 'payment-1', 'name': 'UPI', 'icon': 'mobile'},
    'balanceAfter': 957.5,
  };

  @override
  Future<List<Map<String, dynamic>>> loadTransactions(
    String accountId, {
    int limit = 1000,
  }) async => suggestionTransactions;

  @override
  Future<List<Map<String, dynamic>>> loadCategories(
    String accountId,
    String type,
  ) async {
    loadedLookupTypes.add(type);
    return [
      {
        '_id': type == 'income' ? 'income-category' : 'category-1',
        'name': type == 'income' ? 'Salary' : 'Food',
        'icon': type == 'income' ? 'salary' : 'food',
        'color': '#14B8A6',
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> loadSubcategories(
    String accountId,
    String categoryId,
  ) async => [
    {'_id': 'subcategory-1', 'name': 'Restaurant'},
  ];

  @override
  Future<List<Map<String, dynamic>>> loadPaymentTypes(
    String accountId,
    String type,
  ) async {
    loadedLookupTypes.add(type);
    return [
      {
        '_id': type == 'income' ? 'income-payment' : 'payment-1',
        'name': type == 'income' ? 'Salary deposit' : 'UPI',
        'icon': type == 'income' ? 'bank' : 'mobile',
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> loadAccounts() async => [
    {'_id': 'account-1', 'name': 'Everyday account', 'type': 'BANK'},
    {'_id': 'account-2', 'name': 'Savings account', 'type': 'BANK'},
  ];

  @override
  Future<void> updateTransaction(
    String accountId,
    String transactionId,
    Map<String, dynamic> transaction,
  ) async {
    updatedTransaction = transaction;
  }

  @override
  Future<void> createTransaction(
    String accountId,
    Map<String, dynamic> transaction,
  ) async {
    createdAccountId = accountId;
    createdTransaction = transaction;
  }

  @override
  Future<void> deleteTransaction(
    String accountId,
    String transactionId,
  ) async {}
}
