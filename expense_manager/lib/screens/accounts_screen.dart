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
    this.archiveAccount,
    super.key,
  });
  final ValueChanged<DashboardAccount> onAccountSelected;
  final VoidCallback onBack;
  final Future<List<ManagedAccount>> Function()? loadAccounts;
  final Future<void> Function(String accountId)? deleteAccount;
  final Future<void> Function(String accountId)? archiveAccount;
  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<ManagedAccount> _accounts = const [];
  ManagedAccount? _editing;
  String? _error;
  bool _loading = true, _form = false, _deleting = false;
  bool _showArchived = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result =
          await (widget.loadAccounts ?? AccountService.instance.loadAccounts)();
      if (mounted) {
        setState(() {
          _accounts = result;
          _loading = false;
          _error = null;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  void _openForm([ManagedAccount? account]) => setState(() {
    _editing = account;
    _form = true;
  });
  Future<void> _saved() async {
    setState(() => _form = false);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editing == null ? 'Account created.' : 'Account updated.',
        ),
      ),
    );
    setState(() => _editing = null);
  }

  Future<void> _delete(ManagedAccount account) async {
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await (widget.deleteAccount ?? AccountService.instance.deleteAccount)(
        account.id,
      );
      await _load(showLoading: false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Account deleted.')));
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete account: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _showArchivedWarning(ManagedAccount account) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archived account'),
        content: Text(
          '${account.name} is archived. Unarchive this account to view it and its transactions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _deleting = true);
              try {
                await (widget.archiveAccount ??
                    AccountService.instance.toggleArchiveAccount)(account.id);
                await _load(showLoading: false);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account unarchived.')),
                  );
                }
              } on Exception catch (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Could not unarchive account: $error'),
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _deleting = false);
              }
            },
            icon: const Icon(Icons.unarchive_outlined),
            label: const Text('Unarchive'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_form) {
      return AccountFormScreen(
        account: _editing,
        onCancel: () => setState(() {
          _form = false;
          _editing = null;
        }),
        onSaved: _saved,
      );
    }
    if (_loading && _accounts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _accounts.isEmpty) {
      return _AccountsError(message: _error!, onRetry: _load);
    }
    final active = _accounts.where((a) => !a.isArchived).toList();
    final archived = _accounts.where((a) => a.isArchived).toList();
    final currencies = active.map((a) => a.currency).toSet();
    final total = active.fold<double>(
      0,
      (sum, a) =>
          sum +
          (AccountType.contributesToCombinedBalance(a.type) ? a.balance : 0),
    );
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primaryFor(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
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
                      'Manage Accounts',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      'View, edit and manage your financial accounts.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_vert),
            ],
          ),
          const SizedBox(height: 14),
          _BalanceSummary(
            total: total,
            count: active.length,
            currency: currencies.length == 1 ? currencies.first : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            _InlineError(message: _error!),
          ],
          const SizedBox(height: 14),
          _sectionHeader(
            context,
            'Accounts (${active.length})',
            Icons.layers_outlined,
          ),
          const SizedBox(height: 8),
          if (active.isEmpty) _EmptyAccounts(onAdd: _openForm),
          for (var i = 0; i < active.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _AccountCard(
              account: active[i],
              fallback: _accountColors[i % _accountColors.length],
              onTap: () => _select(active[i]),
              onEdit: () => _openForm(active[i]),
              onDelete: () => _delete(active[i]),
              disabled: _deleting,
            ),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add New Account'),
          ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ArchivedSection(
              accounts: archived,
              expanded: _showArchived,
              onToggle: () => setState(() => _showArchived = !_showArchived),
              onTap: _showArchivedWarning,
              onEdit: _openForm,
              onDelete: _delete,
              disabled: _deleting,
            ),
          ],
        ],
      ),
    );
  }

  void _select(ManagedAccount a) => widget.onAccountSelected(
    DashboardAccount(
      id: a.id,
      name: a.name,
      type: a.type,
      balance: a.balance,
      openingBalance: a.openingBalance,
    ),
  );
}

Widget _sectionHeader(BuildContext context, String text, IconData icon) => Row(
  children: [
    Icon(icon, color: AppTheme.primaryFor(context), size: 24),
    const SizedBox(width: 12),
    Text(text, style: Theme.of(context).textTheme.titleLarge),
  ],
);

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.total,
    required this.count,
    required this.currency,
  });
  final double total;
  final int count;
  final String? currency;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: AppTheme.cardDecoration(
      context,
      gradient: AppTheme.balanceGradientFor(context),
      radius: BorderRadius.circular(16),
      highlighted: true,
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            color: Colors.white,
            size: 27,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Balance',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                currency == null
                    ? 'Multiple currencies'
                    : _money(total, currency!),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(width: 1, height: 46, color: Colors.white24),
        const SizedBox(width: 16),
        Column(
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text(
              'Accounts',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.fallback,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.disabled,
  });
  final ManagedAccount account;
  final Color fallback;
  final VoidCallback onTap, onEdit, onDelete;
  final bool disabled;
  @override
  Widget build(BuildContext context) {
    final color = _accountColor(account.color, fallback);
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 72,
          padding: const EdgeInsets.fromLTRB(13, 7, 7, 7),
          decoration: AppTheme.cardDecoration(
            context,
            radius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(
                    alpha: AppTheme.isDark(context) ? .18 : .12,
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(_accountIcon(account.type), color: color, size: 24),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _accountTypeLabel(account.type),
                      style: theme.textTheme.bodySmall,
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: .08,
                        ),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '${account.currency} (₹)',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _money(account.balance, account.currency),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: account.balance < 0
                          ? AppTheme.expenseFor(context)
                          : AppTheme.primaryFor(context),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      _CardAction(
                        tooltip: 'Edit ${account.name}',
                        icon: Icons.edit_outlined,
                        color: AppTheme.primaryFor(context),
                        onPressed: disabled ? null : onEdit,
                      ),
                      const SizedBox(width: 5),
                      _CardAction(
                        tooltip: 'Delete ${account.name}',
                        icon: Icons.delete_outline,
                        color: theme.colorScheme.error,
                        onPressed: disabled ? null : onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchivedSection extends StatelessWidget {
  const _ArchivedSection({
    required this.accounts,
    required this.expanded,
    required this.onToggle,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.disabled,
  });
  final List<ManagedAccount> accounts;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<ManagedAccount> onTap;
  final ValueChanged<ManagedAccount> onEdit;
  final ValueChanged<ManagedAccount> onDelete;
  final bool disabled;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 9, 8, 9),
    decoration: AppTheme.cardDecoration(
      context,
      radius: BorderRadius.circular(15),
      highlighted: true,
    ),
    child: Column(
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  color: AppTheme.primaryFor(context),
                ),
                const SizedBox(width: 11),
                Text(
                  'Archived Accounts (${accounts.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 8),
          for (var i = 0; i < accounts.length; i++) ...[
            if (i > 0) const SizedBox(height: 7),
            _AccountCard(
              account: accounts[i],
              fallback: Colors.blueGrey,
              onTap: () => onTap(accounts[i]),
              onEdit: () => onEdit(accounts[i]),
              onDelete: () => onDelete(accounts[i]),
              disabled: disabled,
            ),
          ],
        ],
      ],
    ),
  );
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
      iconSize: 17,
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
    padding: const EdgeInsets.all(20),
    decoration: AppTheme.cardDecoration(context),
    child: Column(
      children: [
        Icon(
          Icons.account_balance_wallet_outlined,
          size: 40,
          color: AppTheme.primaryFor(context),
        ),
        const SizedBox(height: 10),
        Text('No accounts yet', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 5),
        Text(
          'Add an account to start tracking your money.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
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
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.error.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      'Could not refresh accounts: $message',
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

const _accountColors = AppTheme.chartPalette;
Color _accountColor(String value, Color fallback) {
  final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
  return parsed == null ? fallback : Color(0xFF000000 | parsed);
}

IconData _accountIcon(String type) => switch (type) {
  'CREDIT_CARD' || 'CARD' => Icons.credit_card_outlined,
  'CASH' => Icons.payments_outlined,
  'BANK' => Icons.account_balance_outlined,
  'SAVINGS' => Icons.savings_outlined,
  'INVESTMENTS' => Icons.layers_outlined,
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
String _money(double value, String currency) => NumberFormat.currency(
  locale: currency == 'INR' ? 'en_IN' : 'en_US',
  name: currency,
  symbol: currency == 'INR' ? '₹' : null,
  decimalDigits: value.truncateToDouble() == value ? 0 : 2,
).format(value);
