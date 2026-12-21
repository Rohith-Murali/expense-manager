import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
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
  final TransactionDetailRepository? transactionRepository;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  List<AccountTransaction>? _transactions;
  AccountTransactionSummary? _summary;
  String? _error;
  String? _summaryError;
  bool _isLoading = true;
  bool _isSummaryLoading = true;
  _AccountPeriod _period = _AccountPeriod.monthly;
  DateTime _periodDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _loadSummary();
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
      _loadTransactions();
      _loadSummary();
    }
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
      _loadTransactions();
      _loadSummary();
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
    final periodUnit = switch (_period) {
      _AccountPeriod.weekly => 'week',
      _AccountPeriod.monthly => 'month',
      _AccountPeriod.yearly => 'year',
    };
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
              if (account.type == 'SAVINGS') ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF047857), Color(0xFF10B981)],
                      ),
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
                child: _PeriodSelector(
                  period: _period,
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
                child: _AccountBalanceCard(
                  account: account,
                  summary: _summary,
                  periodUnit: periodUnit,
                  isSummaryLoading: _isSummaryLoading,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _AccountBudgetCard(account: account),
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

class _AccountBalanceCard extends StatelessWidget {
  const _AccountBalanceCard({
    required this.account,
    required this.summary,
    required this.periodUnit,
    required this.isSummaryLoading,
  });

  final DashboardAccount account;
  final AccountTransactionSummary? summary;
  final String periodUnit;
  final bool isSummaryLoading;

  @override
  Widget build(BuildContext context) {
    final isCreditCard = account.type == 'CREDIT_CARD';
    final isDark = AppTheme.isDark(context);
    final outlineColor = isDark ? AppTheme.primaryBright : AppTheme.primaryDark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.balanceGradientFor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: outlineColor.withValues(alpha: .5)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: isDark ? .16 : .10),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCreditCard ? 'OUTSTANDING BALANCE' : 'CURRENT BALANCE',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .78),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .9,
                      ),
                    ),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _currencyFormat.format(account.balance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .18),
                  ),
                ),
                child: Icon(
                  isCreditCard
                      ? Icons.credit_card_outlined
                      : Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: .2)),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _BalanceMetric(
                  label: 'Income this $periodUnit',
                  amount: summary?.income,
                  icon: Icons.south_west,
                  isLoading: isSummaryLoading,
                ),
              ),
              Container(
                width: 1,
                height: 34,
                color: Colors.white.withValues(alpha: .2),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _BalanceMetric(
                    label: 'Spent this $periodUnit',
                    amount: summary?.expenses,
                    icon: Icons.north_east,
                    isLoading: isSummaryLoading,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountBudgetCard extends StatelessWidget {
  const _AccountBudgetCard({required this.account});

  final DashboardAccount account;

  @override
  Widget build(BuildContext context) {
    final budget = account.monthlyBudget;
    final spent = account.monthlyExpenses;
    final hasBudget = budget > 0;
    final remaining = budget - spent;
    final progress = hasBudget ? (spent / budget).clamp(0, 1).toDouble() : 0.0;
    final progressColor = remaining < 0
        ? AppTheme.expenseFor(context)
        : AppTheme.primaryFor(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly budget',
                      style: TextStyle(
                        color: _textColor(context),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat('MMMM yyyy', 'en_IN').format(DateTime.now()),
                      style: TextStyle(
                        color: _mutedColor(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                color: AppTheme.primaryFor(context),
                size: 21,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BudgetMetric(
                  label: 'Total budget',
                  value: _currencyFormat.format(budget),
                  color: _textColor(context),
                ),
              ),
              Expanded(
                child: _BudgetMetric(
                  label: 'Spent',
                  value: _currencyFormat.format(spent),
                  color: AppTheme.expenseFor(context),
                ),
              ),
              Expanded(
                child: _BudgetMetric(
                  label: 'Remaining',
                  value: hasBudget ? _currencyFormat.format(remaining) : '—',
                  color: remaining < 0
                      ? AppTheme.expenseFor(context)
                      : AppTheme.incomeFor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppTheme.isDark(context)
                  ? AppTheme.border
                  : AppTheme.lightBorder,
              color: progressColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetMetric extends StatelessWidget {
  const _BudgetMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: _mutedColor(context), fontSize: 10),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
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

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.period,
    required this.label,
    required this.canMoveForward,
    required this.onSelect,
    required this.onMove,
  });

  final _AccountPeriod period;
  final String label;
  final bool canMoveForward;
  final ValueChanged<_AccountPeriod> onSelect;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppTheme.primaryFor(context);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _PeriodOption(
                label: 'Weekly',
                selected: period == _AccountPeriod.weekly,
                onTap: () => onSelect(_AccountPeriod.weekly),
              ),
              const SizedBox(width: 6),
              _PeriodOption(
                label: 'Monthly',
                selected: period == _AccountPeriod.monthly,
                onTap: () => onSelect(_AccountPeriod.monthly),
              ),
              const SizedBox(width: 6),
              _PeriodOption(
                label: 'Yearly',
                selected: period == _AccountPeriod.yearly,
                onTap: () => onSelect(_AccountPeriod.yearly),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous period',
                onPressed: () => onMove(-1),
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  foregroundColor: accent,
                  backgroundColor: theme.colorScheme.surface,
                  side: BorderSide(color: _borderColor(context)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: _textColor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed: canMoveForward ? () => onMove(1) : null,
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  foregroundColor: accent,
                  backgroundColor: theme.colorScheme.surface,
                  side: BorderSide(color: _borderColor(context)),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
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
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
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
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({
    required this.label,
    required this.amount,
    required this.icon,
    required this.isLoading,
  });

  final String label;
  final double? amount;
  final IconData icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: .86), size: 17),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .72),
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 3),
              if (isLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount == null ? '—' : _currencyFormat.format(amount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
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
                                color: color.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                isTransfer
                                    ? Icons.swap_horiz
                                    : _categoryIcon(transaction.categoryIcon),
                                color: color,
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
                                          color: AppTheme.primaryFor(context),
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
