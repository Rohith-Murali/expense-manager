import 'package:expense_manager/screens/budget_screen.dart';
import 'package:expense_manager/services/budget_service.dart';
import 'package:expense_manager/services/dashboard_service.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('budget overview fits narrow screens in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const snapshot = BudgetSnapshot(
      monthlyAmount: 25000,
      categories: [
        BudgetCategory(
          id: 'food',
          name: 'Food & Dining',
          icon: 'food',
          color: '#14B8A6',
          amount: 6000,
          spent: 5480,
          budgetId: 'budget-1',
          subcategories: [
            BudgetSubcategory(
              id: 'groceries',
              name: 'Groceries',
              amount: 0,
              spent: 0,
              budgetId: null,
              icon: 'groceries',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'transport',
              name: 'Transport',
              amount: 100,
              spent: 90,
              budgetId: 'budget-transport',
              icon: 'transport',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'utilities',
              name: 'Utilities',
              amount: 100,
              spent: 80,
              budgetId: 'budget-utilities',
              icon: 'utilities',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'threshold-75',
              name: 'At 75 percent',
              amount: 100,
              spent: 75,
              budgetId: 'budget-75',
              icon: 'other',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'threshold-76',
              name: 'Above 75 percent',
              amount: 100,
              spent: 76,
              budgetId: 'budget-76',
              icon: 'other',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'threshold-90',
              name: 'At 90 percent',
              amount: 100,
              spent: 90,
              budgetId: 'budget-90',
              icon: 'other',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'threshold-91',
              name: 'Above 90 percent',
              amount: 100,
              spent: 91,
              budgetId: 'budget-91',
              icon: 'other',
              color: '#14B8A6',
            ),
            BudgetSubcategory(
              id: 'unbudgeted-spending',
              name: 'Unbudgeted spending',
              amount: 0,
              spent: 10,
              budgetId: null,
              icon: 'other',
              color: '#14B8A6',
            ),
          ],
        ),
      ],
    );

    for (final theme in [AppTheme.dark, AppTheme.light]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(theme.brightness),
          theme: theme,
          home: Scaffold(
            body: BudgetScreen(
              account: account,
              onBack: () {},
              key: ValueKey(theme.brightness),
              loadSnapshot: (_, _) async => snapshot,
              loadTransactions: (_, _) async => const [],
              loadCategoryHistory:
                  ({required accountId, required categoryId}) async => [
                    BudgetCategoryPeriod(
                      month: 1,
                      year: 2026,
                      amount: 6000,
                      spent: 5480,
                    ),
                  ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Daily account'), findsOneWidget);
      expect(find.text('Account'), findsNothing);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('91% used'), findsOneWidget);
      expect(find.text('Monthly budget'), findsOneWidget);
      expect(find.text('Total budget'), findsOneWidget);
      expect(find.text('Spent'), findsOneWidget);
      expect(find.text('Remaining'), findsOneWidget);
      expect(find.text('22% spent'), findsOneWidget);
      expect(find.text('Allocated ₹6,000'), findsOneWidget);
      final monthlyProgress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );
      expect(monthlyProgress.value, closeTo(5480 / 25000, 0.0001));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Expand Food & Dining'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('Unbudgeted spending'), findsOneWidget);
      expect(find.text('₹0'), findsWidgets);
      final progressBars = tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .toList();
      expect(progressBars, hasLength(10));
      expect(progressBars[3].color, AppTheme.warning);
      expect(progressBars[4].color, AppTheme.warning);
      expect(
        progressBars[5].color,
        AppTheme.primaryFor(tester.element(find.text('At 75 percent'))),
      );
      expect(progressBars[6].color, AppTheme.warning);
      expect(progressBars[7].color, AppTheme.warning);
      expect(
        progressBars[8].color,
        AppTheme.expenseFor(tester.element(find.text('Above 90 percent'))),
      );
      expect(
        progressBars.last.color,
        AppTheme.expenseFor(tester.element(find.text('Unbudgeted spending'))),
      );
      expect(progressBars.last.value, 0);
      await tester.tap(find.text('Food & Dining'));
      await tester.pumpAndSettle();
      expect(find.text('All-time category summary'), findsOneWidget);
      expect(find.text('Monthly budgets'), findsOneWidget);
      expect(find.text('January 2026'), findsOneWidget);
      await tester.tap(find.text('January 2026'));
      await tester.pumpAndSettle();
      expect(
        find.text('No transactions found for this category and month.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('unbudgeted category spending stays red without filling bars', (
    tester,
  ) async {
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const snapshot = BudgetSnapshot(
      monthlyAmount: 1000,
      categories: [
        BudgetCategory(
          id: 'unbudgeted',
          name: 'Unbudgeted',
          icon: 'other',
          color: '#14B8A6',
          amount: 0,
          spent: 20,
          budgetId: null,
          subcategories: [
            BudgetSubcategory(
              id: 'unbudgeted-subcategory',
              name: 'Unbudgeted subcategory',
              amount: 0,
              spent: 10,
              budgetId: null,
              icon: 'other',
              color: '#14B8A6',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetScreen(
            account: account,
            onBack: () {},
            loadSnapshot: (_, _) async => snapshot,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand Unbudgeted'));
    await tester.pumpAndSettle();

    final progressBars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    expect(progressBars, hasLength(3));
    for (final bar in progressBars.skip(1)) {
      expect(bar.value, 0);
      expect(
        bar.color,
        AppTheme.expenseFor(tester.element(find.text('Unbudgeted'))),
      );
    }

    void expectSpentAmountIsRed(Finder finder) {
      final spentText = tester.widget<Text>(finder);
      final textSpan = spentText.textSpan! as TextSpan;
      final amountSpan = textSpan.children!.first as TextSpan;
      expect(
        amountSpan.style?.color,
        AppTheme.expenseFor(tester.element(finder)),
      );
    }

    expectSpentAmountIsRed(find.textContaining('₹20 spent').first);
    expectSpentAmountIsRed(find.textContaining('₹10 spent').first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('copy-from lists only periods with saved budgets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final current = DateTime.now();
    final source = DateTime(current.year, current.month - 1);
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const snapshot = BudgetSnapshot(monthlyAmount: 0, categories: []);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetScreen(
            account: account,
            onBack: () {},
            loadSnapshot: (_, _) async => snapshot,
            loadPeriods: (_) async => [
              BudgetPeriod(
                month: source.month,
                year: source.year,
                count: 123456,
              ),
              BudgetPeriod(month: current.month, year: current.year, count: 1),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Copy from'));
    await tester.pumpAndSettle();

    expect(find.textContaining('(123456 budgets)'), findsOneWidget);
    expect(find.textContaining('(1 budget)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('budget dialogs fit narrow screens and close safely', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const longCategory = 'Household transportation and long-distance travel';
    const snapshot = BudgetSnapshot(
      monthlyAmount: 20000,
      categories: [
        BudgetCategory(
          id: 'food',
          name: 'Food',
          icon: 'food',
          color: '#14B8A6',
          amount: 6000,
          spent: 1000,
          budgetId: 'budget-food',
          subcategories: [
            BudgetSubcategory(
              id: 'groceries',
              name: 'Groceries',
              amount: 0,
              spent: 0,
              budgetId: null,
              icon: 'groceries',
              color: '#14B8A6',
            ),
          ],
        ),
        BudgetCategory(
          id: 'transport',
          name: longCategory,
          icon: 'transport',
          color: '#14B8A6',
          amount: 0,
          spent: 0,
          budgetId: null,
          subcategories: [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetScreen(
            account: account,
            onBack: () {},
            loadSnapshot: (_, _) async => snapshot,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add budget'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a category'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await tester.tap(find.text(longCategory).last);
    await tester.pumpAndSettle();
    expect(find.text('Add category budget'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Expand Food'));
    await tester.pumpAndSettle();
    final addSubcategoryBudget = find.byTooltip('Add Groceries budget');
    await tester.ensureVisible(addSubcategoryBudget);
    await tester.pumpAndSettle();
    await tester.tap(addSubcategoryBudget);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), '500');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('amount fields omit trailing decimals and allow fractions', (
    tester,
  ) async {
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const snapshot = BudgetSnapshot(
      monthlyAmount: 1250,
      categories: [
        BudgetCategory(
          id: 'food',
          name: 'Food',
          icon: 'food',
          color: '#14B8A6',
          amount: 600,
          spent: 100,
          budgetId: 'budget-food',
          subcategories: [
            BudgetSubcategory(
              id: 'groceries',
              name: 'Groceries',
              amount: 120.5,
              spent: 30,
              budgetId: 'budget-groceries',
              icon: 'groceries',
              color: '#14B8A6',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetScreen(
            account: account,
            onBack: () {},
            loadSnapshot: (_, _) async => snapshot,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> expectAmountField(Finder trigger, String expected) async {
      await tester.ensureVisible(trigger);
      await tester.pumpAndSettle();
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final field = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(field.controller!.text, expected);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    }

    await expectAmountField(find.byTooltip('Edit monthly budget'), '1250');
    await expectAmountField(find.byTooltip('Edit Food budget'), '600');

    await tester.tap(find.byTooltip('Expand Food'));
    await tester.pumpAndSettle();
    final subcategoryEdit = find.byTooltip('Edit Groceries budget');
    await tester.ensureVisible(subcategoryEdit);
    await tester.pumpAndSettle();
    await tester.tap(subcategoryEdit);
    await tester.pumpAndSettle();
    var amountField = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(amountField.controller!.text, '120.5');
    await tester.enterText(find.byType(TextFormField), '121.75');
    amountField = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(amountField.controller!.text, '121.75');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('category deletion warns that subcategory budgets are removed', (
    tester,
  ) async {
    const account = DashboardAccount(
      id: 'account-1',
      name: 'Daily account',
      type: 'BANK',
      balance: 10000,
    );
    const snapshot = BudgetSnapshot(
      monthlyAmount: 20000,
      categories: [
        BudgetCategory(
          id: 'food',
          name: 'Food',
          icon: 'food',
          color: '#14B8A6',
          amount: 6000,
          spent: 1000,
          budgetId: 'budget-food',
          subcategories: [
            BudgetSubcategory(
              id: 'groceries',
              name: 'Groceries',
              amount: 1000,
              spent: 500,
              budgetId: 'budget-groceries',
              icon: 'groceries',
              color: '#14B8A6',
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetScreen(
            account: account,
            onBack: () {},
            loadSnapshot: (_, _) async => snapshot,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final deleteButton = find.byTooltip('Delete Food budget');
    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Delete category budget?'), findsOneWidget);
    expect(
      find.textContaining(
        'will also delete 1 subcategory budget. This cannot be undone.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
