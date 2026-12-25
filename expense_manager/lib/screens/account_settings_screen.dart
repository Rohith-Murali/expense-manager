import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/account_service.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';
import 'account_form_screen.dart';

/// Account-scoped settings presented in the same compact visual language as
/// the Account Settings reference design.
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({
    required this.account,
    required this.onBack,
    required this.onNavigate,
    this.loadAccount,
    this.archiveAccount,
    this.deleteAccount,
    super.key,
  });

  final DashboardAccount account;
  final VoidCallback onBack;
  final ValueChanged<String> onNavigate;
  final Future<ManagedAccount?> Function(String accountId)? loadAccount;
  final Future<void> Function(String accountId)? archiveAccount;
  final Future<void> Function(String accountId)? deleteAccount;

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  ManagedAccount? _account;
  String? _error;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final account = widget.loadAccount != null
          ? await widget.loadAccount!(widget.account.id)
          : (await AccountService.instance.loadAccounts())
                .cast<ManagedAccount?>()
                .firstWhere(
                  (item) => item?.id == widget.account.id,
                  orElse: () => null,
                );
      if (!mounted) return;
      setState(() {
        _account = account;
        _isLoading = false;
        _error = account == null ? 'Account details could not be found.' : null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _archive() async {
    final confirmed = await _confirm(
      title: 'Archive account?',
      message: 'Hide this account from active accounts? Its transaction data will remain available.',
      confirmLabel: 'Archive',
      confirmColor: AppTheme.warningFor(context),
    );
    if (confirmed != true || !mounted) return;
    await _runAccountAction(
      () =>
          (widget.archiveAccount ??
          AccountService.instance.toggleArchiveAccount)(widget.account.id),
      successMessage: 'Account archived.',
      onSuccess: widget.onBack,
    );
  }

  Future<void> _delete() async {
    final confirmed = await _confirm(
      title: 'Delete account?',
      message: 'Permanently delete this account and its data? This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppTheme.errorFor(context),
    );
    if (confirmed != true || !mounted) return;
    await _runAccountAction(
      () => (widget.deleteAccount ?? AccountService.instance.deleteAccount)(
        widget.account.id,
      ),
      successMessage: 'Account deleted.',
      onSuccess: widget.onBack,
    );
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _runAccountAction(
    Future<void> Function() action, {
    required String successMessage,
    required VoidCallback onSuccess,
  }) async {
    setState(() => _isBusy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
      onSuccess();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update account: $error')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _openEdit() {
    if (_account == null) return;
    setState(() => _isEditing = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing && _account != null) {
      return AccountFormScreen(
        account: _account,
        onCancel: () => setState(() => _isEditing = false),
        onSaved: () async {
          setState(() => _isEditing = false);
          await _loadAccount();
        },
      );
    }

    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_account == null) {
      return _SettingsError(
        message: _error ?? 'Unable to load account.',
        onRetry: _loadAccount,
      );
    }

    final account = _account!;
    return RefreshIndicator(
      onRefresh: _loadAccount,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _Header(onBack: widget.onBack),
          const SizedBox(height: 14),
          _AccountHero(account: account, onEdit: _openEdit),
          const SizedBox(height: 18),
          const _SectionTitle(
            icon: Icons.description_outlined,
            title: 'Account Details',
          ),
          const SizedBox(height: 8),
          _DetailsCard(account: account),
          const SizedBox(height: 18),
          const _SectionTitle(
            icon: Icons.layers_outlined,
            title: 'Account Data',
          ),
          const SizedBox(height: 8),
          _SettingsActionTile(
            icon: Icons.folder_open_outlined,
            title: 'Manage Categories',
            subtitle: 'Add, edit or remove categories for this account',
            onTap: () => widget.onNavigate('Account Categories'),
          ),
          const SizedBox(height: 8),
          _SettingsActionTile(
            icon: Icons.credit_card_outlined,
            title: 'Manage Payment Types',
            subtitle: 'Set and manage payment types for this account',
            onTap: () => widget.onNavigate('Account Payment Types'),
          ),
          const SizedBox(height: 18),
          const _SectionTitle(
            icon: Icons.settings_outlined,
            title: 'Account Actions',
          ),
          const SizedBox(height: 8),
          _SettingsActionTile(
            icon: Icons.archive_outlined,
            title: 'Archive Account',
            subtitle: 'Hide this account from active accounts',
            accent: AppTheme.warningFor(context),
            onTap: _isBusy ? null : _archive,
          ),
          const SizedBox(height: 8),
          _SettingsActionTile(
            icon: Icons.delete_outline,
            title: 'Delete Account',
            subtitle: 'Permanently delete this account and its data',
            accent: AppTheme.expenseFor(context),
            onTap: _isBusy ? null : _delete,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CompactBackButton(onPressed: onBack, tooltip: 'Back to account'),
      const SizedBox(width: 12),
      Text('Account Settings', style: Theme.of(context).textTheme.titleLarge),
      const Spacer(),
      IconButton(
        onPressed: () {},
        icon: const Icon(Icons.more_vert),
        tooltip: 'More options',
      ),
    ],
  );
}

class _AccountHero extends StatelessWidget {
  const _AccountHero({required this.account, required this.onEdit});
  final ManagedAccount account;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.primaryFor(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: AppTheme.cardDecoration(
        context,
        highlighted: true,
        radius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _IconContainer(icon: _accountIcon(account), large: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  _accountTypeLabel(account.type),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit'),
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              side: BorderSide(color: accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.account});
  final ManagedAccount account;

  @override
  Widget build(BuildContext context) {
    final rows = [
      (Icons.sell_outlined, 'Account Name', account.name),
      (
        Icons.account_balance_outlined,
        'Account Type',
        _accountTypeLabel(account.type),
      ),
      (
        Icons.savings_outlined,
        'Current Balance',
        NumberFormat.currency(
          locale: 'en_IN',
          symbol: '₹',
          decimalDigits: 0,
        ).format(account.balance),
      ),
      (Icons.currency_rupee, 'Currency', '${account.currency} (₹)'),
      (
        Icons.description_outlined,
        'Description',
        account.description.isEmpty ? 'No description' : account.description,
      ),
    ];
    return Container(
      decoration: AppTheme.cardDecoration(
        context,
        radius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _DetailRow(icon: rows[i].$1, label: rows[i].$2, value: rows[i].$3),
            if (i < rows.length - 1)
              Divider(height: 1, color: AppTheme.borderFor(context)),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 31,
    child: Row(
      children: [
        Icon(icon, size: 19, color: AppTheme.primaryFor(context)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppTheme.primaryFor(context), size: 23),
      const SizedBox(width: 10),
      Text(title, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppTheme.primaryFor(context);
    final disabled = onTap == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: AppTheme.cardDecoration(
            context,
            radius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              _IconContainer(icon: icon, color: color, disabled: disabled),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: disabled
                            ? AppTheme.textMutedFor(context)
                            : color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: disabled
                    ? AppTheme.textMutedFor(context)
                    : AppTheme.textPrimaryFor(context),
                size: 25,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconContainer extends StatelessWidget {
  const _IconContainer({
    required this.icon,
    this.color,
    this.large = false,
    this.disabled = false,
  });
  final IconData icon;
  final Color? color;
  final bool large;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final iconColor = disabled
        ? AppTheme.textMutedFor(context)
        : (color ?? AppTheme.primaryFor(context));
    final size = large ? 58.0 : 46.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: iconColor.withValues(
          alpha: AppTheme.isDark(context) ? .16 : .12,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: iconColor, size: large ? 29 : 24),
    );
  }
}

class _SettingsError extends StatelessWidget {
  const _SettingsError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            color: AppTheme.errorFor(context),
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

IconData _accountIcon(ManagedAccount account) {
  return switch (account.type) {
    'BANK' => Icons.account_balance_outlined,
    'CASH' => Icons.payments_outlined,
    'CREDIT_CARD' => Icons.credit_card_outlined,
    'SAVINGS' => Icons.savings_outlined,
    _ => Icons.account_balance_wallet_outlined,
  };
}

String _accountTypeLabel(String value) => switch (value) {
  'BANK' => 'Bank Account',
  'CASH' => 'Cash Account',
  'CREDIT_CARD' => 'Credit Card',
  'SAVINGS' => 'Savings Account',
  _ => value.replaceAll('_', ' '),
};
