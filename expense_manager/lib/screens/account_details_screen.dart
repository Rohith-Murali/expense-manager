import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/account_service.dart';
import '../services/budget_service.dart';
import '../services/dashboard_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';
import '../widgets/compact_back_button.dart';
import 'transaction_detail_screen.dart';

enum _AccountPeriod { weekly, monthly, yearly }

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({
    required this.account,
    required this.onBack,
    required this.onNavigate,
    this.loadTransactions,
    this.loadSummary,
    this.loadBudgetSnapshot,
    this.loadCreditCardCycleSpending,
    this.loadAccountBalance,
    this.transactionRepository,
    this.appLayoutBuilder,
    super.key,
  });

  final DashboardAccount account;
  final VoidCallback onBack;
  final ValueChanged<String> onNavigate;
  final Future<List<AccountTransaction>> Function(
    String accountId, {
    DateTime? startDate,
    DateTime? endDate,
  })?
  loadTransactions;
  final Future<AccountTransactionSummary> Function(
    String accountId, {
    required DateTime startDate,
    required DateTime endDate,
  })?
  loadSummary;
  final Future<BudgetSnapshot> Function(
    DashboardAccount account,
    DateTime period,
  )?
  loadBudgetSnapshot;
  final Future<CreditCardCycleSpending> Function()? loadCreditCardCycleSpending;
  final Future<double> Function(String accountId)? loadAccountBalance;
  final TransactionDetailRepository? transactionRepository;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  List<AccountTransaction>? _transactions;
  AccountTransactionSummary? _summary;
  BudgetSnapshot? _budgetSnapshot;
  CreditCardCycleSpending? _creditCardCycleSpending;
  String? _error;
  String? _summaryError;
  String? _budgetError;
  String? _creditCardCycleError;
  bool _isLoading = true;
  bool _isSummaryLoading = true;
  bool _isBudgetLoading = true;
  bool _isCreditCardCycleLoading = true;
  late double _accountBalance;
  _AccountPeriod _period = _AccountPeriod.monthly;
  DateTime _periodDate = DateTime.now();
  String? _accountBalanceError;

  @override
  void initState() {
    super.initState();
    _accountBalance = widget.account.balance;
    _loadTransactions();
    _loadSummary();
    _loadBudgetSnapshot();
    _loadCreditCardCycleSpending();
    _loadAccountBalance();
  }

  Future<void> _loadBudgetSnapshot() async {
    setState(() {
      _isBudgetLoading = true;
      _budgetError = null;
    });
    try {
      final now = DateTime.now();
      final period = DateTime(now.year, now.month);
      final loader =
          widget.loadBudgetSnapshot ?? BudgetService.instance.loadSnapshot;
      final snapshot = await loader(widget.account, period);
      if (!mounted) return;
      setState(() {
        _budgetSnapshot = snapshot;
        _isBudgetLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _budgetError = error.toString();
        _isBudgetLoading = false;
      });
    }
  }

  Future<void> _loadTransactions() async {
    final range = _periodRange;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final transactions = widget.loadTransactions != null
          ? await widget.loadTransactions!(
              widget.account.id,
              startDate: range.start,
              endDate: range.end,
            )
          : await DashboardService.instance.loadAccountTransactions(
              widget.account.id,
              startDate: range.start,
              endDate: range.end,
              limit: 1000,
            );
      if (!mounted) return;
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSummary() async {
    final range = _periodRange;
    setState(() {
      _isSummaryLoading = true;
      _summaryError = null;
    });

    try {
      final summary = widget.loadSummary != null
          ? await widget.loadSummary!(
              widget.account.id,
              startDate: range.start,
              endDate: range.end,
            )
          : await DashboardService.instance.loadAccountTransactionSummary(
              widget.account.id,
              startDate: range.start,
              endDate: range.end,
            );
      if (!mounted) return;
      setState(() => _summary = summary);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _summaryError = error.toString());
    } finally {
      if (mounted) setState(() => _isSummaryLoading = false);
    }
  }

  Future<void> _loadCreditCardCycleSpending() async {
    setState(() {
      _isCreditCardCycleLoading = true;
      _creditCardCycleError = null;
    });
    try {
      final spending = widget.loadCreditCardCycleSpending != null
          ? await widget.loadCreditCardCycleSpending!()
          : await DashboardService.instance.loadCreditCardCycleSpending();
      if (!mounted) return;
      setState(() {
        _creditCardCycleSpending = spending;
        _creditCardCycleError = spending.warnings.isEmpty
            ? null
            : spending.warnings.join('\n');
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _creditCardCycleError = error.toString());
    } finally {
      if (mounted) setState(() => _isCreditCardCycleLoading = false);
    }
  }

  Future<void> _loadAccountBalance() async {
    setState(() => _accountBalanceError = null);
    try {
      final balance = widget.loadAccountBalance != null
          ? await widget.loadAccountBalance!(widget.account.id)
          : await _fetchAccountBalance();
      if (!mounted) return;
      setState(() => _accountBalance = balance);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _accountBalanceError = error.toString());
    }
  }

  Future<double> _fetchAccountBalance() async {
    final accounts = await AccountService.instance.loadAccounts(
      includeArchived: false,
    );
    for (final account in accounts) {
      if (account.id == widget.account.id) return account.balance;
    }
    throw FormatException(
      'Account ${widget.account.id} was not returned while refreshing its balance.',
    );
  }

  Future<void> _refreshAfterTransactionChange() async {
    await Future.wait([
      _loadTransactions(),
      _loadSummary(),
      _loadBudgetSnapshot(),
      _loadCreditCardCycleSpending(),
      _loadAccountBalance(),
    ]);
  }

  DateTimeRange get _periodRange {
    switch (_period) {
      case _AccountPeriod.weekly:
        final date = DateTime(
          _periodDate.year,
          _periodDate.month,
          _periodDate.day,
        );
        final start = date.subtract(Duration(days: date.weekday - 1));
        return DateTimeRange(
          start: start,
          end: start
              .add(const Duration(days: 7))
              .subtract(const Duration(milliseconds: 1)),
        );
      case _AccountPeriod.monthly:
        final start = DateTime(_periodDate.year, _periodDate.month);
        final end = DateTime(
          _periodDate.year,
          _periodDate.month + 1,
        ).subtract(const Duration(milliseconds: 1));
        return DateTimeRange(start: start, end: end);
      case _AccountPeriod.yearly:
        final start = DateTime(_periodDate.year);
        final end = DateTime(_periodDate.year + 1)
            .subtract(const Duration(milliseconds: 1));
        return DateTimeRange(start: start, end: end);
    }
  }

  String get _periodLabel {
    switch (_period) {
      case _AccountPeriod.weekly:
        final range = _periodRange;
        return '${DateFormat('d MMM').format(range.start)} – '
            '${DateFormat('d MMM yyyy').format(range.end)}';
      case _AccountPeriod.monthly:
        return DateFormat('MMMM yyyy', 'en_IN').format(_periodDate);
      case _AccountPeriod.yearly:
        return '${_periodDate.year}';
    }
  }

  bool get _canMoveForward {
    final now = DateTime.now();
    switch (_period) {
      case _AccountPeriod.weekly:
        final date = DateTime(now.year, now.month, now.day);
        final currentWeekStart = date.subtract(
          Duration(days: date.weekday - 1),
        );
        return _periodRange.start.isBefore(currentWeekStart);
      case _AccountPeriod.monthly:
        return _periodDate.year < now.year ||
            (_periodDate.year == now.year && _periodDate.month < now.month);
      case _AccountPeriod.yearly:
        return _periodDate.year < now.year;
    }
  }

  void _selectPeriod(_AccountPeriod period) {
    if (_period == period) return;
    setState(() {
      _period = period;
      _transactions = null;
      _summary = null;
    });
    _loadTransactions();
    _loadSummary();
  }

  void _movePeriod(int amount) {
    setState(() {
      _periodDate = switch (_period) {
        _AccountPeriod.weekly => DateTime(
          _periodDate.year,
          _periodDate.month,
          _periodDate.day + 7 * amount,
        ),
        _AccountPeriod.monthly => DateTime(
          _periodDate.year,
          _periodDate.month + amount,
        ),
        _AccountPeriod.yearly => DateTime(
          _periodDate.year + amount,
          _periodDate.month,
        ),
      };
      _transactions = null;
      _summary = null;
    });
    _loadTransactions();
    _loadSummary();
  }

  Future<void> _openTransaction(AccountTransaction transaction) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailScreen(
          accountId: widget.account.id,
          transaction: transaction,
          repository: widget.transactionRepository,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (updated == true && mounted) {
      await _refreshAfterTransactionChange();
    }
  }

  Widget _buildCreditCardCycleSpendingCard() {
    final spending = _creditCardCycleSpending;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.borderHighlightFor(context).withValues(alpha: .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primaryFor(context).withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.credit_card_outlined,
                  color: AppTheme.primaryFor(context),
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Credit Card Cycle Spending',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Current billing cycle by card',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _mutedColor(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.credit_card,
                color: AppTheme.isDark(context)
                    ? AppTheme.chartViolet
                    : AppTheme.lightTransfer,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isCreditCardCycleLoading && spending == null)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            )
          else if (spending?.expenses.isEmpty ?? true)
            _TransactionMessage(
              message: _creditCardCycleError == null
                  ? 'No credit cards are available for cycle spending.'
                  : 'Credit card cycle spending could not be loaded.',
              actionLabel: _creditCardCycleError == null ? null : 'Retry',
              onAction: _creditCardCycleError == null
                  ? null
                  : _loadCreditCardCycleSpending,
            )
          else
            ...spending!.expenses.map(_buildCreditCardCycleRow),
          if (_creditCardCycleError != null &&
              spending?.expenses.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _creditCardCycleError!,
                style: TextStyle(
                  color: AppTheme.warningFor(context),
                  fontSize: 11,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Includes expenses charged to each card between the day after the '
            'previous closing date and the current closing date.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: _mutedColor(context),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditCardCycleRow(CreditCardCycleExpense expense) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceColor(context).withValues(alpha: .72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.isDark(context)
                  ? AppTheme.chartViolet.withValues(alpha: .18)
                  : AppTheme.lightVioletGradient.colors.first,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.credit_card_outlined,
              color: AppTheme.isDark(context)
                  ? AppTheme.primaryBright
                  : AppTheme.chartViolet,
              size: 20,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_formatCycleDate(expense.cycleStartDate)} – '
                  '${_formatCycleDate(expense.cycleEndDate)}',
                  style: TextStyle(color: _mutedColor(context), fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _currencyFormat.format(expense.amount),
            style: TextStyle(
              color: _textColor(context),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openNewTransaction() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailScreen.newTransaction(
          accountId: widget.account.id,
          repository: widget.transactionRepository,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (created == true && mounted) {
      await _refreshAfterTransactionChange();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = widget.account;
    final range = _periodRange;
    final periodTransactions =
        (_transactions ?? [])
            .where(
              (transaction) =>
                  transaction.date != null &&
                  !transaction.date!.isBefore(range.start) &&
                  !transaction.date!.isAfter(range.end),
            )
            .toList()
          ..sort((left, right) => right.date!.compareTo(left.date!));
    final recentTransactions = periodTransactions.take(5).toList();
    final transactionRows = <Widget>[];

    if (_isLoading && _transactions == null) {
      transactionRows.add(
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (_error != null && _transactions == null) {
      transactionRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _TransactionMessage(
            message: _error!,
            actionLabel: 'Try again',
            onAction: _loadTransactions,
          ),
        ),
      );
    }
    if (_transactions != null && periodTransactions.isEmpty && _error == null) {
      transactionRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _TransactionMessage(
            message: 'No transactions recorded for $_periodLabel.',
          ),
        ),
      );
    }
    if (_transactions != null && periodTransactions.isNotEmpty) {
      for (var index = 0; index < recentTransactions.length; index++) {
        transactionRows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _TransactionTile(
              transaction: recentTransactions[index],
              dense: true,
              onTap: () => _openTransaction(recentTransactions[index]),
            ),
          ),
        );
        if (index < recentTransactions.length - 1) {
          transactionRows.add(
            Divider(height: 1, thickness: .7, color: theme.dividerColor),
          );
        }
      }
    }
    if (_error != null && _transactions != null) {
      transactionRows
        ..add(const SizedBox(height: 12))
        ..add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _TransactionMessage(
              message: 'Could not refresh transactions. $_error',
              actionLabel: 'Retry',
              onAction: _loadTransactions,
            ),
          ),
        );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RefreshIndicator(
          onRefresh: _loadTransactions,
          color: AppTheme.primaryFor(context),
          backgroundColor: theme.colorScheme.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 104),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    CompactBackButton(
                      tooltip: 'Back to dashboard',
                      onPressed: widget.onBack,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _textColor(context),
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryFor(context)
                            .withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppTheme.primaryFor(context)
                              .withValues(alpha: .24),
                        ),
                      ),
                      child: Text(
                        _accountTypeLabel(account.type),
                        style: TextStyle(
                          color: AppTheme.primaryFor(context),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _CurrentBalanceCard(balance: _accountBalance),
              ),
              if (_accountBalanceError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _TransactionMessage(
                    message:
                        'Could not refresh current balance. '
                        '$_accountBalanceError',
                    actionLabel: 'Retry',
                    onAction: _loadAccountBalance,
                  ),
                ),
              if (account.type == 'SAVINGS') ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppTheme.incomeGradientFor(context),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.savings_outlined,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Funds',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Coming soon',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .82),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.white70,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _PeriodSummaryCard(
                  period: _period,
                  summary: _summary,
                  isLoading: _isSummaryLoading,
                  label: _periodLabel,
                  canMoveForward: _canMoveForward,
                  onSelect: _selectPeriod,
                  onMove: _movePeriod,
                ),
              ),
              if (_summaryError != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _TransactionMessage(
                    message: 'Could not load period summary. $_summaryError',
                    actionLabel: 'Retry',
                    onAction: _loadSummary,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _MonthlyBudgetCard(
                  snapshot: _budgetSnapshot,
                  isLoading: _isBudgetLoading,
                  error: _budgetError,
                  onRetry: _loadBudgetSnapshot,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildCreditCardCycleSpendingCard(),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _AccountActionButton(
                        label: 'Budget',
                        icon: Icons.account_balance_wallet_outlined,
                        onPressed: () => widget.onNavigate('Budgets'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccountActionButton(
                        label: 'Analytics',
                        icon: Icons.bar_chart_outlined,
                        onPressed: () => widget.onNavigate('Reports'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccountActionButton(
                        label: 'Settings',
                        icon: Icons.settings_outlined,
                        onPressed: () => widget.onNavigate('Settings'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recent transactions',
                            style: TextStyle(
                              color: _textColor(context),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${periodTransactions.length} in $_periodLabel',
                            style: TextStyle(
                              color: _mutedColor(context),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => widget.onNavigate('Transactions'),
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text('Show all'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 40),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              ...transactionRows,
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: _openNewTransaction,
            tooltip: 'Quick add transaction',
            label: const Icon(Icons.add),
            backgroundColor: AppTheme.isDark(context)
                ? AppTheme.cardElevated
                : AppTheme.primaryDark,
            foregroundColor: AppTheme.isDark(context)
                ? AppTheme.primaryBright
                : Colors.white,
          ),
        ),
      ],
    );
  }
}

class _CurrentBalanceCard extends StatelessWidget {
  const _CurrentBalanceCard({required this.balance});

  final double balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        gradient: AppTheme.balanceGradientFor(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Colors.white,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current balance',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _currencyFormat.format(balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBudgetCard extends StatelessWidget {
  const _MonthlyBudgetCard({
    required this.snapshot,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final BudgetSnapshot? snapshot;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budget = snapshot?.monthlyAmount;
    final spent = snapshot?.spent;
    final remaining = budget != null && spent != null ? budget - spent : null;
    final progress = budget == null || budget <= 0 || spent == null
        ? 0.0
        : (spent / budget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.borderHighlightFor(context).withValues(alpha: .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly budget',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              _BudgetSummaryMetric(
                label: 'Budget',
                amount: budget,
                isLoading: isLoading,
                color: AppTheme.primaryFor(context),
              ),
              _BudgetSummaryMetric(
                label: 'Spent',
                amount: spent,
                isLoading: isLoading,
                color: AppTheme.expenseFor(context),
              ),
              _BudgetSummaryMetric(
                label: 'Remaining',
                amount: remaining,
                isLoading: isLoading,
                color: remaining != null && remaining < 0
                    ? AppTheme.expenseFor(context)
                    : AppTheme.incomeFor(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: remaining != null && remaining < 0
                  ? AppTheme.expenseFor(context)
                  : AppTheme.primaryFor(context),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Could not load monthly budget. $error',
                    style: TextStyle(
                      color: AppTheme.warningFor(context),
                      fontSize: 11,
                    ),
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BudgetSummaryMetric extends StatelessWidget {
  const _BudgetSummaryMetric({
    required this.label,
    required this.amount,
    required this.isLoading,
    required this.color,
  });

  final String label;
  final double? amount;
  final bool isLoading;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _mutedColor(context),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _formatSummaryAmount(amount, isLoading),
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSummaryCard extends StatelessWidget {
  const _PeriodSummaryCard({
    required this.period,
    required this.summary,
    required this.isLoading,
    required this.label,
    required this.canMoveForward,
    required this.onSelect,
    required this.onMove,
  });

  final _AccountPeriod period;
  final AccountTransactionSummary? summary;
  final bool isLoading;
  final String label;
  final bool canMoveForward;
  final ValueChanged<_AccountPeriod> onSelect;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _PeriodMetricData(
        label: 'Income',
        value: _formatSummaryAmount(summary?.income, isLoading),
        icon: Icons.south_west,
        color: AppTheme.incomeFor(context),
        gradient: AppTheme.incomeGradientFor(context),
      ),
      _PeriodMetricData(
        label: 'Expense',
        value: _formatSummaryAmount(summary?.expenses, isLoading),
        icon: Icons.north_east,
        color: AppTheme.expenseFor(context),
        gradient: AppTheme.expenseGradientFor(context),
      ),
      _PeriodMetricData(
        label: 'Transfer',
        value: _formatSummaryAmount(summary?.transfers, isLoading),
        icon: Icons.swap_horiz,
        color: AppTheme.transferFor(context),
        gradient: AppTheme.cyanGradientFor(context),
      ),
      _PeriodMetricData(
        label: 'Repayments received',
        value: _formatSummaryAmount(summary?.repaymentsReceived, isLoading),
        icon: Icons.handshake_outlined,
        color: AppTheme.repaymentFor(context),
        gradient: AppTheme.repaymentGradientFor(context),
      ),
      _PeriodMetricData(
        label: 'Credit card expenses',
        value: _formatSummaryAmount(summary?.creditCardExpenses, isLoading),
        icon: Icons.credit_card_outlined,
        color: AppTheme.creditCardExpenseFor(context),
        gradient: AppTheme.creditCardExpenseGradientFor(context),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.borderHighlightFor(context).withValues(alpha: .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradientFor(context),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Period Summary',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _secondaryColor(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Previous period',
                onPressed: () => onMove(-1),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 30,
                  height: 30,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed: canMoveForward ? () => onMove(1) : null,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 30,
                  height: 30,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _PeriodSelector(period: period, onSelect: onSelect),
          const SizedBox(height: 8),
          _buildMetricRow(metrics.take(3).toList()),
          const SizedBox(height: 6),
          _buildMetricRow(metrics.skip(3).toList()),
        ],
      ),
    );
  }

  Widget _buildMetricRow(List<_PeriodMetricData> metrics) {
    return Row(
      children: [
        for (var index = 0; index < metrics.length; index++) ...[
          if (index > 0) const SizedBox(width: 6),
          Expanded(child: _PeriodMetricTile(metric: metrics[index])),
        ],
      ],
    );
  }
}

String _formatSummaryAmount(double? amount, bool isLoading) =>
    isLoading || amount == null ? '—' : _currencyFormat.format(amount);

class _PeriodMetricData {
  const _PeriodMetricData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;
}

class _PeriodMetricTile extends StatelessWidget {
  const _PeriodMetricTile({required this.metric});

  final _PeriodMetricData metric;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: BoxDecoration(
        gradient: metric.gradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: metric.color.withValues(alpha: .38)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(metric.icon, color: metric.color, size: 17),
          const SizedBox(height: 2),
          Text(
            metric.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppTheme.textPrimaryFor(context),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              metric.value,
              style: TextStyle(
                color: metric.color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.onSelect});

  final _AccountPeriod period;
  final ValueChanged<_AccountPeriod> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.cardFor(context).withValues(alpha: .72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          _PeriodOption(
            label: 'Weekly',
            selected: period == _AccountPeriod.weekly,
            onTap: () => onSelect(_AccountPeriod.weekly),
          ),
          const SizedBox(width: 3),
          _PeriodOption(
            label: 'Monthly',
            selected: period == _AccountPeriod.monthly,
            onTap: () => onSelect(_AccountPeriod.monthly),
          ),
          const SizedBox(width: 3),
          _PeriodOption(
            label: 'Yearly',
            selected: period == _AccountPeriod.yearly,
            onTap: () => onSelect(_AccountPeriod.yearly),
          ),
        ],
      ),
    );
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.primaryFor(context);
    return Expanded(
      child: Material(
        color: selected ? accent.withValues(alpha: .14) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: .4)
                    : Colors.transparent,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? accent : _secondaryColor(context),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountActionButton extends StatelessWidget {
  const _AccountActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: _surfaceColor(context),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _borderColor(context)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: theme.colorScheme.primary, size: 17),
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: _textColor(context),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    this.dense = false,
    this.onTap,
  });

  final AccountTransaction transaction;
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isIncome =
        transaction.type == 'income' || transaction.type == 'transfer-in';
    final isExpense =
        transaction.type == 'expense' || transaction.type == 'transfer-out';
    final color = isIncome
        ? AppTheme.incomeFor(context)
        : isExpense
        ? AppTheme.expenseFor(context)
        : AppTheme.transferFor(context);
    final isTransfer =
        transaction.type == 'transfer-in' || transaction.type == 'transfer-out';
    final paymentType =
        transaction.paymentType ?? (isTransfer ? 'Bank Transfer' : 'Payment');
    final paymentTypeIcon =
        transaction.paymentTypeIcon ?? (isTransfer ? 'bank' : null);
    final categoryColor = parseHexColor(transaction.categoryColor) ?? color;
    final paymentTypeColor =
        parseHexColor(transaction.paymentTypeColor) ??
        AppTheme.primaryFor(context);
    final categoryTitle = isTransfer
        ? 'Transfer'
        : transaction.category ?? _transactionTypeLabel(transaction.type);
    final amountPrefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360;
        final amountWidth = isCompact ? 82.0 : 100.0;
        final iconSize = isCompact ? 38.0 : 44.0;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: dense
                  ? null
                  : BoxDecoration(
                      gradient: AppTheme.cardGradientFor(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borderColor(context)),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.shadow
                              .withValues(
                                alpha: AppTheme.isDark(context) ? .16 : .06,
                              ),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Row(
                  children: [
                    if (!dense) Container(width: 4, color: color),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: dense ? 0 : (isCompact ? 8 : 12),
                          vertical: dense ? 8 : 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: iconSize,
                              height: iconSize,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: categoryColor.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                isTransfer
                                    ? Icons.swap_horiz
                                    : _categoryIcon(transaction.categoryIcon),
                                color: categoryColor,
                                size: isCompact ? 21 : 23,
                              ),
                            ),
                            SizedBox(width: isCompact ? 7 : 10),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: categoryTitle,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (!isTransfer &&
                                            transaction.subcategory != null &&
                                            transaction
                                                .subcategory!
                                                .isNotEmpty) ...[
                                          TextSpan(
                                            text: '  ›  ',
                                            style: TextStyle(
                                              color: _mutedColor(context),
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          TextSpan(
                                            text: transaction.subcategory,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ],
                                      style: TextStyle(
                                        color: _textColor(context),
                                        fontSize: 13,
                                      ),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    transaction.description.isEmpty
                                        ? 'No description'
                                        : transaction.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _secondaryColor(context),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: isCompact ? 6 : 8),
                            SizedBox(
                              width: amountWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      '$amountPrefix${_currencyFormat.format(transaction.amount)}',
                                      style: TextStyle(
                                        color: color,
                                        fontSize: dense
                                            ? 12
                                            : (isCompact ? 13 : 15),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Tooltip(
                                        message: paymentType,
                                        child: Icon(
                                          _paymentIcon(
                                            paymentTypeIcon,
                                            paymentType,
                                          ),
                                          color: paymentTypeColor,
                                          size: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              'Bal: ${_currencyFormat.format(transaction.balanceAfter)}',
                                              style: TextStyle(
                                                color: _secondaryColor(context),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

IconData _categoryIcon(String? identifier) => switch (identifier) {
  'food' => Icons.restaurant_menu,
  'groceries' => Icons.shopping_cart_outlined,
  'transport' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'health' => Icons.health_and_safety_outlined,
  'salary' || 'badgeDollar' => Icons.payments_outlined,
  'business' => Icons.business_center_outlined,
  'freelance' || 'gadgets' => Icons.laptop_outlined,
  'interest' || 'bank' => Icons.account_balance_outlined,
  'gift' => Icons.card_giftcard_outlined,
  'travel' => Icons.flight_outlined,
  'education' => Icons.school_outlined,
  'bills' => Icons.receipt_long_outlined,
  'internet' => Icons.wifi_outlined,
  'tools' => Icons.build_outlined,
  'savings' => Icons.savings_outlined,
  'target' => Icons.track_changes,
  'coins' => Icons.monetization_on_outlined,
  'umbrella' => Icons.umbrella_outlined,
  'package' => Icons.inventory_2_outlined,
  'utilities' || 'electricity' => Icons.bolt_outlined,
  'housePlug' => Icons.power_outlined,
  'phone' || 'mobile' => Icons.smartphone_outlined,
  'television' => Icons.tv_outlined,
  'coffee' => Icons.coffee_outlined,
  'soup' => Icons.soup_kitchen_outlined,
  'apple' => Icons.apple_outlined,
  'shoppingBag' => Icons.shopping_bag_outlined,
  'building' => Icons.apartment_outlined,
  'walletCards' || 'wallet' => Icons.account_balance_wallet_outlined,
  'cash' => Icons.payments_outlined,
  'card' => Icons.credit_card_outlined,
  'train' => Icons.train_outlined,
  'music' => Icons.music_note_outlined,
  'bike' => Icons.pedal_bike_outlined,
  'dress' => Icons.checkroom_outlined,
  'none' => Icons.block_outlined,
  'others' || 'other' || null => Icons.category_outlined,
  _ => Icons.category_outlined,
};

IconData _paymentIcon(String? identifier, String label) {
  final icon = switch (identifier) {
    'mobile' => Icons.smartphone_outlined,
    'cash' => Icons.payments_outlined,
    'card' => Icons.credit_card_outlined,
    'bank' => Icons.account_balance_outlined,
    _ => null,
  };
  if (icon != null) return icon;

  final normalizedLabel = label.toLowerCase();
  if (normalizedLabel.contains('upi')) return Icons.smartphone_outlined;
  if (normalizedLabel.contains('cash')) return Icons.payments_outlined;
  if (normalizedLabel.contains('card')) return Icons.credit_card_outlined;
  if (normalizedLabel.contains('bank') ||
      normalizedLabel.contains('transfer')) {
    return Icons.account_balance_outlined;
  }
  return Icons.payment_outlined;
}

class _TransactionMessage extends StatelessWidget {
  const _TransactionMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final isError = actionLabel != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor(context)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppTheme.border.withValues(alpha: .18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        children: [
          Icon(
            isError ? Icons.cloud_off_outlined : Icons.receipt_long_outlined,
            color: isError
                ? (isDark ? AppTheme.warning : AppTheme.lightWarning)
                : AppTheme.primaryFor(context),
            size: 26,
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedColor(context), fontSize: 13),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

final _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String _formatCycleDate(DateTime value) =>
    DateFormat('d MMM yyyy', 'en_IN').format(value.toUtc());

String _transactionTypeLabel(String type) {
  if (type.isEmpty) return 'Transaction';
  return type
      .split('-')
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

String _accountTypeLabel(String type) {
  if (type.isEmpty) return 'Account';
  return type
      .toLowerCase()
      .split('_')
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

Color _textColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textPrimary : AppTheme.lightTextPrimary;

Color _mutedColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textMuted : AppTheme.lightTextMuted;

Color _secondaryColor(BuildContext context) => AppTheme.isDark(context)
    ? AppTheme.textSecondary
    : AppTheme.lightTextSecondary;

Color _surfaceColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.card : AppTheme.lightCard;

Color _borderColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
