import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/account_type.dart';
import '../services/account_service.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';
import 'account_form_screen.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({
    required this.onAccountSelected,
    required this.onBack,
    this.loadAccounts,
    this.deleteAccount,
    super.key,
  });

  final ValueChanged<DashboardAccount> onAccountSelected;
  final VoidCallback onBack;
  final Future<List<ManagedAccount>> Function()? loadAccounts;
  final Future<void> Function(String accountId)? deleteAccount;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<ManagedAccount> _accounts = const [];
  ManagedAccount? _editingAccount;
  String? _error;
  bool _isLoading = true;
  bool _showForm = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final loader =
          widget.loadAccounts ?? AccountService.instance.loadAccounts;
      final accounts = await loader();
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _isLoading = false;
        _error = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  void _openForm([ManagedAccount? account]) {
    setState(() {
      _editingAccount = account;
      _showForm = true;
    });
  }

  Future<void> _saved() async {
    setState(() => _showForm = false);
    await _loadAccounts();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editingAccount == null ? 'Account created.' : 'Account updated.',
        ),
      ),
    );
    setState(() => _editingAccount = null);
  }

  Future<void> _confirmDelete(ManagedAccount account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: Text(
          'Delete "${account.name}"? Accounts with transactions cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      final delete =
          widget.deleteAccount ?? AccountService.instance.deleteAccount;
      await delete(account.id);
      if (!mounted) return;
      setState(() {
        _accounts = _accounts.where((item) => item.id != account.id).toList();
      });
      await _loadAccounts(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Account deleted.')));
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete account: $error')),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showForm) {
      return AccountFormScreen(
        account: _editingAccount,
        onCancel: () => setState(() {
          _showForm = false;
          _editingAccount = null;
        }),
        onSaved: _saved,
      );
    }

    if (_isLoading && _accounts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _accounts.isEmpty) {
      return _AccountsError(message: _error!, onRetry: _loadAccounts);
    }

    final currencies = _accounts.map((account) => account.currency).toSet();
    final totalBalance = _accounts.fold<double>(
      0,
      (total, account) =>
          total +
          (AccountType.contributesToCombinedBalance(account.type)
              ? account.balance
              : 0),
    );

    return RefreshIndicator(
      onRefresh: _loadAccounts,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Row(
            children: [
              CompactBackButton(
                onPressed: widget.onBack,
                tooltip: 'Back to dashboard',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Accounts',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Manage your financial accounts.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _BalanceSummary(
            totalBalance: totalBalance,
            accountCount: _accounts.length,
            currencies: currencies,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _InlineError(message: _error!),
          ],
          const SizedBox(height: 16),
          if (_accounts.isEmpty)
            _EmptyAccounts(onAdd: _openForm)
          else
            for (var index = 0; index < _accounts.length; index++) ...[
              if (index > 0) const SizedBox(height: 10),
              _AccountCard(
                account: _accounts[index],
                fallbackColor: _accountColors[index % _accountColors.length],
                onTap: () => widget.onAccountSelected(
                  DashboardAccount(
                    id: _accounts[index].id,
                    name: _accounts[index].name,
                    type: _accounts[index].type,
                    balance: _accounts[index].balance,
                    openingBalance: _accounts[index].openingBalance,
                  ),
                ),
                onEdit: () => _openForm(_accounts[index]),
                onDelete: () => _confirmDelete(_accounts[index]),
                actionsDisabled: _isDeleting,
              ),
            ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add New Account'),
          ),
        ],
      ),
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.totalBalance,
    required this.accountCount,
    required this.currencies,
  });

  final double totalBalance;
  final int accountCount;
  final Set<String> currencies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final multiCurrency = currencies.length > 1;
    final currency = currencies.isEmpty ? 'INR' : currencies.first;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.balanceGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Balance',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: .8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  multiCurrency
                      ? 'Multiple currencies'
                      : _money(totalBalance, currency),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 42,
            width: 1,
            color: Colors.white.withValues(alpha: .2),
          ),
          const SizedBox(width: 16),
          Column(
            children: [
              Text(
                '$accountCount',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                accountCount == 1 ? 'Account' : 'Accounts',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: .8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.fallbackColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.actionsDisabled,
  });

  final ManagedAccount account;
  final Color fallbackColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool actionsDisabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _accountColor(account.color, fallbackColor);
    final surface = theme.colorScheme.surface;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: color),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 8, 13, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(
                            alpha: AppTheme.isDark(context) ? .18 : .12,
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          _accountIcon(account.type),
                          color: color,
                          size: 22,
                        ),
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
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _accountTypeLabel(account.type),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _money(account.balance, account.currency),
                            textAlign: TextAlign.end,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: account.balance < 0
                                  ? AppTheme.expenseFor(context)
                                  : AppTheme.primaryFor(context),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _CardAction(
                                tooltip: 'Edit ${account.name}',
                                icon: Icons.edit_outlined,
                                color: AppTheme.primaryFor(context),
                                onPressed: actionsDisabled ? null : onEdit,
                              ),
                              const SizedBox(width: 6),
                              _CardAction(
                                tooltip: 'Delete ${account.name}',
                                icon: Icons.delete_outline,
                                color: theme.colorScheme.error,
                                onPressed: actionsDisabled ? null : onDelete,
                              ),
                            ],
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
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 28,
    height: 28,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      iconSize: 16,
      color: color,
      style: IconButton.styleFrom(
        backgroundColor: color.withValues(alpha: .08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Icon(icon),
    ),
  );
}

class _EmptyAccounts extends StatelessWidget {
  const _EmptyAccounts({required this.onAdd});

  final ValueChanged<ManagedAccount?> onAdd;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      children: [
        Icon(
          Icons.account_balance_wallet_outlined,
          size: 42,
          color: AppTheme.primaryFor(context),
        ),
        const SizedBox(height: 12),
        Text('No accounts yet', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 5),
        Text(
          'Add an account to start tracking your money.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => onAdd(null),
          icon: const Icon(Icons.add),
          label: const Text('Add your first account'),
        ),
      ],
    ),
  );
}

class _AccountsError extends StatelessWidget {
  const _AccountsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.error.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      'Could not refresh accounts: $message',
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

const _accountColors = <Color>[
  Color(0xFF14B8A6),
  Color(0xFF8B5CF6),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFF168BFF),
  Color(0xFFEC4899),
];

Color _accountColor(String value, Color fallback) {
  final hex = value.replaceFirst('#', '');
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? fallback : Color(0xFF000000 | parsed);
}

IconData _accountIcon(String type) => switch (type) {
  'CREDIT_CARD' || 'CARD' => Icons.credit_card_outlined,
  'CASH' => Icons.payments_outlined,
  'BANK' => Icons.account_balance_outlined,
  'SAVINGS' => Icons.savings_outlined,
  'INVESTMENTS' => Icons.trending_up,
  'WALLET' => Icons.account_balance_wallet_outlined,
  _ => Icons.account_balance_wallet_outlined,
};

String _accountTypeLabel(String type) => type
    .toLowerCase()
    .split('_')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

String _money(double value, String currency) {
  final decimalDigits = value.truncateToDouble() == value ? 0 : 2;
  if (currency == 'INR') {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: decimalDigits,
    ).format(value);
  }
  return NumberFormat.currency(
    locale: 'en_US',
    name: currency,
    decimalDigits: decimalDigits,
  ).format(value);
}
