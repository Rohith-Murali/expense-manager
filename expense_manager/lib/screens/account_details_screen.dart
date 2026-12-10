import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({
    required this.account,
    required this.onBack,
    required this.onNavigate,
    this.loadTransactions,
    super.key,
  });

  final DashboardAccount account;
  final VoidCallback onBack;
  final ValueChanged<String> onNavigate;
  final Future<List<AccountTransaction>> Function(String accountId)?
  loadTransactions;

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  List<AccountTransaction>? _transactions;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final loader =
          widget.loadTransactions ??
          DashboardService.instance.loadAccountTransactions;
      final transactions = await loader(widget.account.id);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = widget.account;

    return RefreshIndicator(
      onRefresh: _loadTransactions,
      color: AppTheme.primaryFor(context),
      backgroundColor: theme.colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _surfaceColor(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderColor(context)),
                ),
                child: IconButton(
                  tooltip: 'Back to dashboard',
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ACCOUNT DETAILS',
                      style: TextStyle(
                        color: AppTheme.primaryFor(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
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
                  color: AppTheme.primaryFor(context).withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppTheme.primaryFor(context).withValues(alpha: .24),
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
          const SizedBox(height: 18),
          _AccountBalanceCard(account: account),
          const SizedBox(height: 14),
          Row(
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
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transactions',
                      style: TextStyle(
                        color: _textColor(context),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Recent account activity',
                      style: TextStyle(
                        color: _mutedColor(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (_transactions != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceColor(context),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _borderColor(context)),
                  ),
                  child: Text(
                    '${_transactions!.length}',
                    style: TextStyle(
                      color: _secondaryColor(context),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading && _transactions == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 44),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _transactions == null)
            _TransactionMessage(
              message: _error!,
              actionLabel: 'Try again',
              onAction: _loadTransactions,
            )
          else if (_transactions!.isEmpty)
            _TransactionMessage(
              message: 'No transactions have been recorded for this account.',
            )
          else
            for (var index = 0; index < _transactions!.length; index++) ...[
              if (index > 0) const SizedBox(height: 9),
              _TransactionTile(transaction: _transactions![index]),
            ],
          if (_error != null && _transactions != null) ...[
            const SizedBox(height: 12),
            _TransactionMessage(
              message: 'Could not refresh transactions. ${_error!}',
              actionLabel: 'Retry',
              onAction: _loadTransactions,
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountBalanceCard extends StatelessWidget {
  const _AccountBalanceCard({required this.account});

  final DashboardAccount account;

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
                  label: 'Income this month',
                  amount: account.monthlyIncome,
                  icon: Icons.south_west,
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
                    label: 'Spent this month',
                    amount: account.monthlyExpenses,
                    icon: Icons.north_east,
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

class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({
    required this.label,
    required this.amount,
    required this.icon,
  });

  final String label;
  final double amount;
  final IconData icon;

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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _currencyFormat.format(amount),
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
    final isDark = AppTheme.isDark(context);
    return Material(
      color: _surfaceColor(context),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _borderColor(context)),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppTheme.border.withValues(alpha: .18),
                      blurRadius: 9,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 20),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: _textColor(context),
                      fontSize: 12,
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
  const _TransactionTile({required this.transaction});

  final AccountTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final isIncome =
        transaction.type == 'income' || transaction.type == 'transfer-in';
    final isExpense =
        transaction.type == 'expense' || transaction.type == 'transfer-out';
    final color = isIncome
        ? AppTheme.incomeFor(context)
        : isExpense
        ? AppTheme.expenseFor(context)
        : AppTheme.transferFor(context);
    final title = transaction.description.isNotEmpty
        ? transaction.description
        : transaction.category ?? _transactionTypeLabel(transaction.type);
    final subtitle = [
      if (transaction.category != null &&
          transaction.category != transaction.description)
        transaction.category!,
      if (transaction.date != null)
        DateFormat('d MMM yyyy · h:mm a').format(transaction.date!)
      else
        'Date unavailable',
    ].join(' · ');
    final prefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor(context)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppTheme.border.withValues(alpha: .20),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isIncome
                  ? Icons.south_west
                  : isExpense
                  ? Icons.north_east
                  : Icons.swap_horiz,
              color: color,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _mutedColor(context), fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '$prefix${_currencyFormat.format(transaction.amount)}',
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
