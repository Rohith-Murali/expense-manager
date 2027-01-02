import 'package:expense_manager/screens/credit_card_details_screen.dart';
import 'package:expense_manager/services/account_service.dart';
import 'package:expense_manager/services/credit_card_service.dart';
import 'package:expense_manager/services/dashboard_service.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en_IN');
  });

  test('credit card summary parses statement and reserved receipt data', () {
    final summary = CreditCardSummary.fromJson({
      'account': {
        'currency': 'INR',
        'creditLimit': 20000,
        'statementClosingDay': 7,
        'paymentDueDays': 20,
      },
      'outstandingBalance': 473,
      'availableCredit': 19527,
      'reservedFunds': 400,
      'statements': [
        {
          '_id': 'statement-1',
          'periodStart': '2026-11-08T00:00:00.000Z',
          'periodEnd': '2026-12-07T00:00:00.000Z',
          'dueDate': '2026-12-27T00:00:00.000Z',
          'statementBalance': -1804,
          'purchases': 800,
        },
      ],
      'reservedReceipts': [
        {
          '_id': 'receipt-1',
          'destinationAccountId': {'_id': 'bank-1', 'name': 'Bank'},
          'reservedAmount': 400,
          'date': '2026-11-10T00:00:00.000Z',
          'participantName': 'Alex',
        },
      ],
      'upcomingObligation': null,
    });

    expect(summary.outstandingBalance, 473);
    expect(summary.statements.single.statementBalance, -1804);
    expect(summary.reservedReceipts.single.destinationAccountId, 'bank-1');
    expect(summary.reservedReceipts.single.destinationAccountName, 'Bank');
  });

  testWidgets('credit card screen loads history and records a payment', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final repository = _FakeCreditCardRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: CreditCardDetailsScreen(
            account: const DashboardAccount(
              id: 'card-1',
              name: 'Credit Card',
              type: 'CREDIT_CARD',
              balance: 473,
            ),
            onBack: () {},
            repository: repository,
            loadTransactions: (_) async => [
              AccountTransaction(
                id: 'card-expense-1',
                type: 'expense',
                amount: 85,
                date: DateTime.utc(2026, 12, 1),
                description: 'Coffee purchase',
                category: 'Food',
                categoryIcon: 'food',
                balanceAfter: 473,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Credit Card'), findsOneWidget);
    expect(find.byTooltip('Back to accounts'), findsOneWidget);
    expect(
      tester.getSize(find.byTooltip('Back to accounts')),
      const Size(36, 36),
    );
    expect(find.text('Card Summary'), findsOneWidget);
    expect(find.text('OUTSTANDING'), findsOneWidget);
    expect(find.text('AVAILABLE CREDIT'), findsOneWidget);
    expect(find.text('CREDIT LIMIT'), findsOneWidget);
    expect(find.text('RESERVED REPAYMENTS'), findsOneWidget);
    expect(find.text('Statement History'), findsOneWidget);
    expect(find.text('Recent Payments'), findsOneWidget);
    expect(find.text('8 Nov 2026 – 7 Dec 2026'), findsOneWidget);
    expect(find.text('Payment to Simply Save'), findsOneWidget);
    expect(find.text('Archived Bank'), findsNothing);
    expect(find.text('Card account'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Payment amount',
      ),
      '500',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record Payment'));
    await tester.pumpAndSettle();

    expect(repository.recordedCardId, 'card-1');
    expect(repository.recordedSourceId, 'bank-1');
    expect(repository.recordedAmount, 500);
    expect(repository.recordedDescription, 'Payment to Credit Card');
    expect(repository.recordedAllocations, isEmpty);
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(find.text('Payment recorded.'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('Recent transactions'), findsOneWidget);
    expect(find.text('Coffee purchase'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit card screen uses the shared light and dark themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final repository = _FakeCreditCardRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: CreditCardDetailsScreen(
              account: const DashboardAccount(
                id: 'card-1',
                name: 'Credit Card',
                type: 'CREDIT_CARD',
                balance: 473,
              ),
              onBack: () {},
              repository: repository,
              loadTransactions: (_) async => const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Upcoming obligation'), findsOneWidget);
      expect(
        find.text('No closed statement is currently due.'),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.text('₹400.00')).style?.color,
        AppTheme.isDark(tester.element(find.text('₹400.00')))
            ? AppTheme.repayment
            : AppTheme.lightRepayment,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('recording a payment includes selected repayment allocations', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final repository = _FakeCreditCardRepository(includeReservedReceipt: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: CreditCardDetailsScreen(
            account: const DashboardAccount(
              id: 'card-1',
              name: 'Credit Card',
              type: 'CREDIT_CARD',
              balance: 473,
            ),
            onBack: () {},
            repository: repository,
            loadTransactions: (_) async => const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Payment amount',
      ),
      '100',
    );
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.hintText == 'Amount',
      ),
      '50',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record Payment'));
    await tester.pumpAndSettle();

    expect(repository.recordedAllocations, [
      {'receiptId': 'receipt-1', 'amount': 50.0},
    ]);
    expect(tester.takeException(), isNull);
  });
}

class _FakeCreditCardRepository implements CreditCardRepository {
  _FakeCreditCardRepository({this.includeReservedReceipt = false});

  final bool includeReservedReceipt;
  String? recordedCardId;
  String? recordedSourceId;
  double? recordedAmount;
  String? recordedDescription;
  List<Map<String, dynamic>> recordedAllocations = const [];

  @override
  Future<List<ManagedAccount>> loadAccounts() async => const [
    ManagedAccount(
      id: 'bank-1',
      name: 'Bank',
      type: 'BANK',
      balance: 1000,
      openingBalance: 1000,
      currency: 'INR',
      color: '#14B8A6',
      description: '',
      icon: 'bank',
    ),
    ManagedAccount(
      id: 'archived-bank',
      name: 'Archived Bank',
      type: 'BANK',
      balance: 1000,
      openingBalance: 1000,
      currency: 'INR',
      color: '#14B8A6',
      description: '',
      icon: 'bank',
      isArchived: true,
    ),
    ManagedAccount(
      id: 'card-account',
      name: 'Card account',
      type: 'CREDIT_CARD',
      balance: 473,
      openingBalance: 0,
      currency: 'INR',
      color: '#14B8A6',
      description: '',
      icon: 'card',
    ),
  ];

  @override
  Future<List<CreditCardPayment>> loadPayments(String accountId) async => [
    CreditCardPayment(
      id: 'payment-1',
      amount: 500,
      date: DateTime.utc(2026, 11, 10),
      description: 'Payment to Simply Save',
      sourceAccountName: 'Bank',
    ),
  ];

  @override
  Future<CreditCardSummary> loadSummary(String accountId) async =>
      CreditCardSummary(
        currency: 'INR',
        creditLimit: 20000,
        statementClosingDay: 7,
        paymentDueDays: 20,
        outstandingBalance: 473,
        availableCredit: 19527,
        reservedFunds: 400,
        statements: [
          CreditCardStatement(
            id: 'statement-1',
            periodStart: DateTime.utc(2026, 11, 8),
            periodEnd: DateTime.utc(2026, 12, 7),
            dueDate: DateTime.utc(2026, 12, 27),
            statementBalance: -1804,
            purchases: 800,
          ),
        ],
        reservedReceipts: includeReservedReceipt
            ? [
                CreditCardReservedReceipt(
                  id: 'receipt-1',
                  destinationAccountId: 'bank-1',
                  reservedAmount: 75,
                  date: DateTime.utc(2026, 11, 10),
                  participantName: 'Alex',
                  destinationAccountName: 'Bank',
                ),
              ]
            : const [],
      );

  @override
  Future<void> recordPayment({
    required String cardId,
    required String sourceAccountId,
    required double amount,
    required String description,
    required List<Map<String, dynamic>> repaymentAllocations,
  }) async {
    recordedCardId = cardId;
    recordedSourceId = sourceAccountId;
    recordedAmount = amount;
    recordedDescription = description;
    recordedAllocations = repaymentAllocations;
  }
}
