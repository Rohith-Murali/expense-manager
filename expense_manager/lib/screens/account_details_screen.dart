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

        return Container(
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor(context)),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.shadow
                    .withValues(alpha: AppTheme.isDark(context) ? .16 : .06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Row(
              children: [
                Container(width: 4, color: color),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 8 : 12,
                      vertical: 12,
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
                                    fontSize: isCompact ? 13 : 15,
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
