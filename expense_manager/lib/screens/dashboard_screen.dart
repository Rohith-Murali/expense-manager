import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icons.dart';
import '../models/account_type.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.userName,
    required this.onNavigate,
    this.onAccountSelected,
    this.loadOverview,
    super.key,
  });

  final String userName;
  final ValueChanged<String> onNavigate;
  final ValueChanged<DashboardAccount>? onAccountSelected;
  final Future<DashboardOverview> Function()? loadOverview;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardOverview? _overview;
  String? _error;
  bool _isLoading = true;
  bool _isBalanceVisible = true;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final loader =
          widget.loadOverview ?? DashboardService.instance.loadOverview;

      final overview = await loader();

      if (!mounted) return;

      setState(() {
        _overview = overview;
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
    final overview = _overview;

    if (_isLoading && overview == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && overview == null) {
      return _DashboardError(message: _error!, onRetry: _loadOverview);
    }

    final data = overview!;

    return RefreshIndicator(
      onRefresh: _loadOverview,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 400 ? 16.0 : 20.0;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              18,
              horizontalPadding,
              28,
            ),
            children: [
              _Welcome(name: widget.userName),
              const SizedBox(height: 14),
              _BalanceCard(
                data: data,
                isVisible: _isBalanceVisible,
                onVisibilityChanged: () {
                  setState(() => _isBalanceVisible = !_isBalanceVisible);
                },
              ),
              const SizedBox(height: 18),
              _ObligationsSection(
                obligations: data.obligations,
                onViewAll: () => widget.onNavigate('Repayments'),
              ),
              const SizedBox(height: 18),
              _SavingsProgressCard(
                data: data,
                onViewDetails: () => widget.onNavigate('Savings'),
              ),
              const SizedBox(height: 18),
              _AccountsSection(
                accounts: data.accounts,
                onOpen: () => widget.onNavigate('Accounts'),
                onAccountSelected: widget.onAccountSelected,
              ),
              if (_error != null || data.warnings.isNotEmpty) ...[
                const SizedBox(height: 14),
                _Notice(message: _error ?? data.warnings.join(' ')),
              ],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// ACCOUNT DASHBOARD
// ============================================================

class AccountDashboardScreen extends StatefulWidget {
  const AccountDashboardScreen({
    required this.onNavigate,
    this.loadOverview,
    super.key,
  });

  final ValueChanged<String> onNavigate;
  final Future<DashboardOverview> Function()? loadOverview;

  @override
  State<AccountDashboardScreen> createState() => _AccountDashboardScreenState();
}

class _AccountDashboardScreenState extends State<AccountDashboardScreen> {
  DashboardOverview? _overview;
  DashboardAccount? _selectedAccount;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final loader =
          widget.loadOverview ?? DashboardService.instance.loadOverview;
      final overview = await loader();
      if (!mounted) return;

      final selected = _selectedAccount == null
          ? (overview.accounts.isEmpty ? null : overview.accounts.first)
          : overview.accounts.cast<DashboardAccount?>().firstWhere(
              (account) => account?.id == _selectedAccount!.id,
              orElse: () =>
                  overview.accounts.isEmpty ? null : overview.accounts.first,
            );

      setState(() {
        _overview = overview;
        _selectedAccount = selected;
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
    if (_isLoading && _overview == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _overview == null) {
      return _DashboardError(message: _error!, onRetry: _load);
    }

    final overview = _overview!;
    final account = _selectedAccount;

    if (account == null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 140),
            _CardSurface(
              child: Column(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, size: 44),
                  const SizedBox(height: 12),
                  Text(
                    'No accounts added yet',
                    style: TextStyle(
                      color: _text(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isDark = AppTheme.isDark(context);
    final isCreditCard = account.type == 'CREDIT_CARD';
    final budgetRemaining = account.monthlyBudget - account.monthlyExpenses;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Text(
            'Account overview',
            style: TextStyle(
              color: AppTheme.primaryFor(context),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  account.name,
                  style: TextStyle(
                    color: _text(context),
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PopupMenuButton<DashboardAccount>(
                tooltip: 'Switch account',
                onSelected: (selected) {
                  setState(() => _selectedAccount = selected);
                },
                itemBuilder: (_) => [
                  for (final item in overview.accounts)
                    PopupMenuItem(value: item, child: Text(item.name)),
                ],
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _surface(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border(context)),
                  ),
                  child: Icon(
                    Icons.swap_horiz,
                    color: AppTheme.primaryFor(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Balance, budget, savings, and account activity.',
            style: TextStyle(color: _secondary(context), fontSize: 13),
          ),
          const SizedBox(height: 18),

          if (account.balance < 0 && !isCreditCard)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.expense.withValues(alpha: .12)
                    : AppTheme.lightExpense.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.expenseFor(context).withValues(alpha: .45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: AppTheme.expenseFor(context),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account balance is negative',
                          style: TextStyle(
                            color: AppTheme.expenseFor(context),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Review recent activity and add funds.',
                          style: TextStyle(
                            color: _secondary(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          _CardSurface(
            gradient: AppTheme.balanceGradientFor(context),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCreditCard ? 'Outstanding' : 'Current balance',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _rupees(account.balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _AccountSummaryChip(
                      label: 'Income',
                      value: _rupees(account.monthlyIncome),
                      color: AppTheme.incomeFor(context),
                    ),
                    _AccountSummaryChip(
                      label: 'Expenses',
                      value: _rupees(account.monthlyExpenses),
                      color: AppTheme.expenseFor(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _SectionTitle(
            title: 'Monthly budget',
            trailing: DateFormat('MMM yyyy').format(DateTime.now()),
          ),
          const SizedBox(height: 10),
          _CardSurface(
            padding: const EdgeInsets.all(16),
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
                            'Available to spend',
                            style: TextStyle(
                              color: _secondary(context),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            account.monthlyBudget > 0
                                ? _rupees(budgetRemaining)
                                : 'No budget set',
                            style: TextStyle(
                              color: budgetRemaining < 0
                                  ? AppTheme.expenseFor(context)
                                  : _text(context),
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _IconBox(
                      icon: Icons.account_balance_wallet_outlined,
                      color: AppTheme.primaryFor(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: account.monthlyBudget > 0
                        ? (account.monthlyExpenses / account.monthlyBudget)
                              .clamp(0, 1)
                              .toDouble()
                        : 0,
                    minHeight: 7,
                    backgroundColor: isDark
                        ? AppTheme.border
                        : AppTheme.lightBorder,
                    color: budgetRemaining < 0
                        ? AppTheme.expenseFor(context)
                        : AppTheme.primaryFor(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_rupees(account.monthlyExpenses)} spent of '
                  '${account.monthlyBudget > 0 ? _rupees(account.monthlyBudget) : 'no budget'}',
                  style: TextStyle(color: _secondary(context), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _CardSurface(
            gradient: AppTheme.savingsGradientFor(context),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _IconBox(
                  icon: Icons.savings_outlined,
                  color: AppTheme.primaryFor(context),
                  size: 46,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Savings linked',
                        style: TextStyle(
                          color: _secondary(context),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _rupees(overview.totalSaved),
                        style: TextStyle(
                          color: _text(context),
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => widget.onNavigate('Savings'),
                  icon: Icon(
                    Icons.arrow_forward,
                    color: AppTheme.primaryFor(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _SectionTitle(title: 'Recurring transactions'),
          const SizedBox(height: 10),
          _CardSurface(
            child: overview.obligations.isEmpty
                ? Text(
                    'No recurring transactions are marked for this account.',
                    style: TextStyle(color: _secondary(context), fontSize: 13),
                  )
                : Column(
                    children: [
                      for (
                        var index = 0;
                        index < overview.obligations.take(3).length;
                        index++
                      ) ...[
                        if (index > 0) ...[
                          const SizedBox(height: 10),
                          Divider(color: _border(context), height: 1),
                          const SizedBox(height: 10),
                        ],
                        _ObligationRow(obligation: overview.obligations[index]),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 18),

          _SectionTitle(title: 'Quick actions'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  label: 'Income',
                  icon: Icons.north_east,
                  color: AppTheme.incomeFor(context),
                  onTap: () => widget.onNavigate('Income'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  label: 'Expense',
                  icon: Icons.south_west,
                  color: AppTheme.expenseFor(context),
                  onTap: () => widget.onNavigate('Expenses'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  label: 'Transfer',
                  icon: Icons.swap_horiz,
                  color: AppTheme.transferFor(context),
                  onTap: () => widget.onNavigate('Transfers'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountSummaryChip extends StatelessWidget {
  const _AccountSummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 132),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .78),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ObligationRow extends StatelessWidget {
  const _ObligationRow({required this.obligation});

  final DashboardObligation obligation;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconBox(
          icon: Icons.repeat,
          color: AppTheme.primaryFor(context),
          size: 42,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                obligation.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _text(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                obligation.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _secondary(context), fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _rupees(obligation.amount),
          style: TextStyle(
            color: _text(context),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _UpcomingObligationRow extends StatelessWidget {
  const _UpcomingObligationRow({required this.obligation});

  final DashboardObligation obligation;

  @override
  Widget build(BuildContext context) {
    final isCardPayment = obligation.title.toLowerCase().contains('card');
    final title = obligation.title.replaceFirst(
      RegExp(r'\s+card payment$', caseSensitive: false),
      '',
    );
    final subtitle = obligation.dueDate == null
        ? obligation.subtitle
        : 'Due on ${DateFormat('d MMM yyyy').format(obligation.dueDate!)}';
    final color = isCardPayment
        ? AppTheme.chartViolet
        : AppTheme.primaryFor(context);

    return Row(
      children: [
        _IconBox(
          icon: isCardPayment ? Icons.credit_card_outlined : Icons.repeat,
          color: color,
          size: 38,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _text(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _secondary(context), fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _rupeesWithPaise(obligation.amount),
          style: TextStyle(
            color: AppTheme.expenseFor(context),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _surface(context),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withValues(alpha: .35)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: _text(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = switch (now.hour) {
      < 12 => 'Good Morning',
      < 17 => 'Good Afternoon',
      _ => 'Good Evening',
    };
    final nameLabel = name.trim().isEmpty ? 'there' : name.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 112,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _DashboardLandscapePainter(
                    isDark: AppTheme.isDark(context),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: '$greeting, ',
                      style: TextStyle(
                        color: _text(context),
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                      children: [
                        TextSpan(
                          text: '$nameLabel! ',
                          style: TextStyle(color: AppTheme.primaryFor(context)),
                        ),
                        const TextSpan(text: '👋'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Here’s your financial overview',
                    style: TextStyle(color: _secondary(context), fontSize: 13),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        color: _text(context),
                        size: 16,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        DateFormat('EEE, d MMM yyyy').format(now),
                        style: TextStyle(
                          color: _secondary(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardLandscapePainter extends CustomPainter {
  const _DashboardLandscapePainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final sunColor = isDark
        ? AppTheme.primaryBright.withValues(alpha: .3)
        : AppTheme.chartYellow.withValues(alpha: .22);
    canvas.drawCircle(
      Offset(size.width * .84, size.height * .34),
      19,
      Paint()..color = sunColor,
    );

    final backHill = Path()
      ..moveTo(size.width * .35, size.height)
      ..quadraticBezierTo(
        size.width * .61,
        size.height * .52,
        size.width * .81,
        size.height * .77,
      )
      ..quadraticBezierTo(
        size.width * .91,
        size.height * .94,
        size.width,
        size.height * .55,
      )
      ..lineTo(size.width, size.height)
      ..close();
    final frontHill = Path()
      ..moveTo(size.width * .58, size.height)
      ..quadraticBezierTo(
        size.width * .78,
        size.height * .65,
        size.width,
        size.height * .82,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas
      ..drawPath(
        backHill,
        Paint()
          ..color = isDark
              ? AppTheme.tealDeep.withValues(alpha: .24)
              : AppTheme.primary.withValues(alpha: .12),
      )
      ..drawPath(
        frontHill,
        Paint()
          ..color = isDark
              ? AppTheme.backgroundTertiary.withValues(alpha: .62)
              : AppTheme.primaryDark.withValues(alpha: .09),
      );
  }

  @override
  bool shouldRepaint(_DashboardLandscapePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// ============================================================
// BALANCE CARD
// ============================================================

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.data,
    required this.isVisible,
    required this.onVisibilityChanged,
  });

  final DashboardOverview data;
  final bool isVisible;
  final VoidCallback onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isDark
              ? AppTheme.borderHighlight.withValues(alpha: .6)
              : AppTheme.lightBorderHighlight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: isDark ? .08 : .05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _IconBox(
                icon: Icons.account_balance_wallet_outlined,
                color: AppTheme.primaryFor(context),
                size: 48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Balance',
                      style: TextStyle(
                        color: _secondary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        isVisible ? _rupees(data.totalBalance) : '••••••',
                        style: TextStyle(
                          color: _text(context),
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isVisible ? 'Hide balance' : 'Show balance',
                onPressed: onVisibilityChanged,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: _text(context),
                  size: 21,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: _border(context)),
          ),
          Row(
            children: [
              Expanded(
                child: _DashboardMonthMetric(
                  icon: Icons.south_west,
                  label: 'Total Income',
                  amount: data.monthlyIncome,
                  color: AppTheme.incomeFor(context),
                ),
              ),
              Container(width: 1, height: 58, color: _border(context)),
              Expanded(
                child: _DashboardMonthMetric(
                  icon: Icons.north_east,
                  label: 'Total Expense',
                  amount: data.monthlyExpenses,
                  color: AppTheme.expenseFor(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardMonthMetric extends StatelessWidget {
  const _DashboardMonthMetric({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          _IconBox(icon: icon, color: color, size: 34),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label\nThis Month',
                  style: TextStyle(
                    color: _secondary(context),
                    fontSize: 10,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _rupeesWithPaise(amount),
                    style: TextStyle(
                      color: color,
                      fontSize: 15,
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

class _ObligationsSection extends StatelessWidget {
  const _ObligationsSection({
    required this.obligations,
    required this.onViewAll,
  });

  final List<DashboardObligation> obligations;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final upcoming = obligations.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardSectionHeading(
          icon: Icons.calendar_month_outlined,
          title: 'Upcoming Obligations',
          action: 'View All',
          onAction: onViewAll,
        ),
        const SizedBox(height: 9),
        _CardSurface(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: upcoming.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Text(
                    'No upcoming obligations.',
                    style: TextStyle(color: _secondary(context), fontSize: 12),
                  ),
                )
              : Column(
                  children: [
                    for (var index = 0; index < upcoming.length; index++) ...[
                      if (index > 0)
                        Divider(height: 1, color: _border(context)),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: _UpcomingObligationRow(
                          obligation: upcoming[index],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _SavingsProgressCard extends StatelessWidget {
  const _SavingsProgressCard({required this.data, required this.onViewDetails});

  final DashboardOverview data;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final target = data.goals.fold<double>(
      0,
      (total, goal) => total + goal.targetAmount,
    );
    final progress = target > 0
        ? (data.totalSaved / target).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final percent = (progress * 100).round();
    final isDark = AppTheme.isDark(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardSectionHeading(
          icon: Icons.track_changes,
          title: 'Savings',
          action: 'View Details',
          onAction: onViewDetails,
        ),
        const SizedBox(height: 9),
        _CardSurface(
          gradient: AppTheme.savingsGradientFor(context),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _IconBox(
                icon: Icons.track_changes,
                color: AppTheme.primaryFor(context),
                size: 48,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _rupees(data.totalSaved),
                              style: TextStyle(
                                color: _text(context),
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (target > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryFor(context)
                                  .withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$percent%',
                              style: TextStyle(
                                color: isDark
                                    ? AppTheme.primaryBright
                                    : AppTheme.primaryDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      target > 0
                          ? 'of ${_rupees(target)} goal${data.goals.length == 1 ? '' : 's'}'
                          : 'Start a savings goal to track progress',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _secondary(context),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        backgroundColor: isDark
                            ? AppTheme.darkProgressTrack
                            : AppTheme.lightProgressTrack,
                        color: AppTheme.primaryFor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardSectionHeading extends StatelessWidget {
  const _DashboardSectionHeading({
    required this.icon,
    required this.title,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryFor(context), size: 21),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: _text(context),
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.primaryFor(context),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(action, style: const TextStyle(fontSize: 11)),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, size: 17),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ACCOUNTS
// ============================================================

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({
    required this.accounts,
    required this.onOpen,
    this.onAccountSelected,
  });

  final List<DashboardAccount> accounts;
  final VoidCallback onOpen;
  final ValueChanged<DashboardAccount>? onAccountSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardSectionHeading(
          icon: Icons.layers_outlined,
          title: 'Accounts',
          action: 'Manage Accounts',
          onAction: onOpen,
        ),
        const SizedBox(height: 9),
        if (accounts.isEmpty)
          _CardSurface(
            child: Row(
              children: [
                _IconBox(
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppTheme.primaryFor(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No accounts added yet.',
                    style: TextStyle(color: _secondary(context)),
                  ),
                ),
                IconButton(
                  onPressed: onOpen,
                  icon: Icon(
                    Icons.arrow_forward,
                    color: AppTheme.primaryFor(context),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var index = 0; index < accounts.length; index++) ...[
                if (index > 0) const SizedBox(height: 10),
                _AccountCard(
                  account: accounts[index],
                  onTap: () {
                    final selectAccount = onAccountSelected;
                    if (selectAccount == null) {
                      onOpen();
                    } else {
                      selectAccount(accounts[index]);
                    }
                  },
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.onTap});

  final DashboardAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _accountColor(account.color, AppTheme.primaryFor(context));

    return Material(
      color: _surface(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 6),
              _IconBox(
                icon: AppIcons.iconData(account.icon),
                color: accent,
                size: 42,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            account.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _text(context),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 108,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _rupees(account.balance),
                                style: TextStyle(
                                  color: account.balance < 0
                                      ? AppTheme.expenseFor(context)
                                      : AppTheme.incomeFor(context),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _accountTypeLabel(account.type),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _secondary(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _accountTypeLabel(String type) {
  return switch (type) {
    'BANK' => 'Bank Account',
    'CREDIT_CARD' => 'Credit Card',
    'CARD' => 'Card',
    'CASH' => 'Cash Account',
    'SAVINGS' => 'Savings Account',
    'RESERVE' => 'Reserve Account',
    'INVESTMENTS' => 'Investment Account',
    'WALLET' => 'Wallet',
    _ => AccountType.fromCode(type).label,
  };
}

Color _accountColor(String value, Color fallback) {
  final normalized = value.replaceFirst('#', '');
  final parsed = int.tryParse(normalized, radix: 16);
  return parsed == null ? fallback : Color(0xFF000000 | parsed);
}

// ============================================================
// REUSABLE COMPONENTS
// ============================================================

class _CardSurface extends StatelessWidget {
  const _CardSurface({
    required this.child,
    this.gradient,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? _surface(context) : null,
        gradient: gradient ?? AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border(context)),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: _border(context).withValues(alpha: .28),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: _text(context),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(color: _secondary(context), fontSize: 13),
          ),
      ],
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, required this.color, this.size = 48});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: .12)),
      ),
      child: Icon(icon, color: color, size: size * .52),
    );
  }
}

// ============================================================
// NOTICE AND ERROR
// ============================================================

class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final warningColor = AppTheme.isDark(context)
        ? AppTheme.warning
        : AppTheme.lightWarning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warningColor.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: warningColor.withValues(alpha: .35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: warningColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: _text(context),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _CardSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _IconBox(
                icon: Icons.cloud_off_outlined,
                color: AppTheme.expenseFor(context),
                size: 54,
              ),
              const SizedBox(height: 14),
              Text(
                'Could not load your financial overview',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _text(context),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: _secondary(context), fontSize: 13),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// THEME HELPERS
// ============================================================

Color _text(BuildContext context) {
  return Theme.of(context).colorScheme.onSurface;
}

Color _secondary(BuildContext context) {
  return AppTheme.isDark(context)
      ? AppTheme.textSecondary
      : AppTheme.lightTextSecondary;
}

Color _surface(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color _border(BuildContext context) {
  return AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
}

// ============================================================
// FORMATTER
// ============================================================

String _rupees(double value) {
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(value);
}

String _rupeesWithPaise(double value) {
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  ).format(value);
}
