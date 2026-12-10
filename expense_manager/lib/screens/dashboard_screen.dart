
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.userName,
    required this.onNavigate,
    this.loadOverview,
    super.key,
  });

  final String userName;
  final ValueChanged<String> onNavigate;
  final Future<DashboardOverview> Function()? loadOverview;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardOverview? _overview;
  String? _error;
  bool _isLoading = true;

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
      return _DashboardError(
        message: _error!,
        onRetry: _loadOverview,
      );
    }

    final data = overview!;
    // final isDark = AppTheme.isDark(context);

    return RefreshIndicator(
      onRefresh: _loadOverview,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding =
              constraints.maxWidth < 400 ? 16.0 : 20.0;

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
              const SizedBox(height: 22),

              _BalanceCard(
                data: data,
                onManage: () => widget.onNavigate('Accounts'),
              ),
              const SizedBox(height: 24),

              _AccountsSection(
                accounts: data.accounts,
                onOpen: () => widget.onNavigate('Accounts'),
              ),
              const SizedBox(height: 24),

              _SectionTitle(
                title: 'This Month',
                trailing: DateFormat('MMM yyyy').format(DateTime.now()),
              ),
              const SizedBox(height: 12),

              _MonthSummary(data: data),
              const SizedBox(height: 16),

              _MonthlyOverview(
                data: data,
                onDetails: () => widget.onNavigate('Expenses'),
              ),
              const SizedBox(height: 16),

              _SavingsCard(
                data: data,
                onManage: () => widget.onNavigate('Savings'),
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
// WELCOME
// ============================================================

class _Welcome extends StatelessWidget {
  const _Welcome({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).colorScheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Welcome back, ',
            style: TextStyle(
              color: text,
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(
                text: name.isEmpty ? 'there' : name,
                style: TextStyle(
                  color: AppTheme.primaryFor(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'A clear view of your money this month.',
          style: TextStyle(
            color: _secondary(context),
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// BALANCE CARD
// ============================================================

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.data,
    required this.onManage,
  });

  final DashboardOverview data;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.balanceGradientFor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? AppTheme.primaryBright.withValues(alpha: .75)
              : AppTheme.primaryDark.withValues(alpha: .35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(
              alpha: isDark ? .16 : .12,
            ),
            blurRadius: isDark ? 22 : 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -25,
            child: _WaveDecoration(
              color: Colors.white.withValues(
                alpha: isDark ? .12 : .10,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _IconBox(
                    icon: Icons.account_balance_wallet_outlined,
                    color: Colors.white,
                    size: 62,
                    background: Colors.white.withValues(alpha: .16),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current balance',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _rupees(data.totalBalance),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Across ${data.accounts.length} '
                          '${data.accounts.length == 1 ? 'account' : 'accounts'}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: onManage,
                icon: const Icon(Icons.layers_outlined, size: 19),
                label: const Text('Manage accounts'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: .65),
                  ),
                  backgroundColor: Colors.white.withValues(alpha: .10),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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

// ============================================================
// ACCOUNTS
// ============================================================

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({
    required this.accounts,
    required this.onOpen,
  });

  final List<DashboardAccount> accounts;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'My Accounts',
          trailing:
              '${accounts.length} ${accounts.length == 1 ? 'account' : 'accounts'}',
        ),
        const SizedBox(height: 12),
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
          SizedBox(
            height: 125,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: accounts.length,
              separatorBuilder: (_, index) =>
                  const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return _AccountCard(
                  account: accounts[index],
                  onTap: onOpen,
                );
              },
            ),
          ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.onTap,
  });

  final DashboardAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCreditCard = account.type == 'CREDIT_CARD';

    return SizedBox(
      width: 190,
      child: Material(
        color: _surface(context),
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: AppTheme.cardGradientFor(context),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _IconBox(
                      icon: isCreditCard
                          ? Icons.credit_card_outlined
                          : Icons.account_balance_wallet_outlined,
                      color: AppTheme.primaryFor(context),
                      size: 38,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 13,
                      color: _muted(context),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _text(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _accountTypeLabel(account.type),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _muted(context),
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _rupees(account.balance),
                          style: TextStyle(
                            color: _text(context),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _accountTypeLabel(String type) {
  return type
      .toLowerCase()
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

// ============================================================
// MONTH SUMMARY
// ============================================================

class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.data});

  final DashboardOverview data;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: 'Income',
            amount: data.monthlyIncome,
            icon: Icons.south_west,
            color: AppTheme.incomeFor(context),
            gradient: AppTheme.incomeGradientFor(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryCard(
            title: 'Expenses',
            amount: data.monthlyExpenses,
            icon: Icons.north_east,
            color: AppTheme.expenseFor(context),
            gradient: AppTheme.expenseGradientFor(context),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  final String title;
  final double amount;
  final IconData icon;
  final Color color;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: color.withValues(alpha: isDark ? .65 : .30),
        ),
      ),
      child: Row(
        children: [
          _IconBox(
            icon: icon,
            color: color,
            size: 42,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _rupees(amount),
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.textPrimary
                          : AppTheme.lightTextPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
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

// ============================================================
// MONTHLY OVERVIEW
// ============================================================

class _MonthlyOverview extends StatelessWidget {
  const _MonthlyOverview({
    required this.data,
    required this.onDetails,
  });

  final DashboardOverview data;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final ratio = data.monthlyBudget <= 0
        ? 0.0
        : (data.monthlyExpenses / data.monthlyBudget)
            .clamp(0.0, 1.0)
            .toDouble();

    final percent = data.monthlyBudget <= 0
        ? 0
        : (data.monthlyExpenses / data.monthlyBudget * 100).round();

    final remaining = math.max(
      0,
      data.monthlyBudget - data.monthlyExpenses,
    ).toDouble();

    final isDark = AppTheme.isDark(context);

    return _CardSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _SectionTitle(
            title: 'Monthly Overview',
            action: 'Details',
            onAction: onDetails,
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final chartSize = constraints.maxWidth < 350
                  ? 112.0
                  : 132.0;

              final chart = SizedBox(
                width: chartSize,
                height: chartSize,
                child: CustomPaint(
                  painter: _DonutPainter(
                    progress: ratio,
                    color: AppTheme.primaryFor(context),
                    track: isDark
                        ? AppTheme.border
                        : AppTheme.lightBorder,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: TextStyle(
                            color: _text(context),
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Spent',
                          style: TextStyle(
                            color: _secondary(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              final rows = Column(
                children: [
                  _BreakdownRow(
                    label: 'Income',
                    amount: data.monthlyIncome,
                    color: AppTheme.incomeFor(context),
                  ),
                  _BreakdownRow(
                    label: 'Expenses',
                    amount: data.monthlyExpenses,
                    color: AppTheme.expenseFor(context),
                  ),
                  _BreakdownRow(
                    label: 'Remaining',
                    amount: remaining,
                    color: AppTheme.transferFor(context),
                    showDivider: false,
                  ),
                ],
              );

              return Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Center(child: chart),
                  ),
                  Container(
                    width: 1,
                    height: 120,
                    color: _border(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: rows,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    required this.color,
    this.showDivider = true,
  });

  final String label;
  final double amount;
  final Color color;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(color: _border(context)),
              )
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: _secondary(context),
                fontSize: 12,
              ),
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _rupees(amount),
                style: TextStyle(
                  color: _text(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SAVINGS AND GOALS
// ============================================================

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({
    required this.data,
    required this.onManage,
  });

  final DashboardOverview data;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    final metrics = [
      _SavingsMetric(
        icon: Icons.savings_outlined,
        label: 'Total saved',
        value: _rupees(data.totalSaved),
      ),
      _SavingsMetric(
        icon: Icons.layers_outlined,
        label: 'Buckets',
        value: '${data.bucketCount}',
      ),
      _SavingsMetric(
        icon: Icons.track_changes,
        label: 'Active goals',
        value: '${data.goalCount}',
      ),
      _SavingsMetric(
        icon: Icons.check_circle_outline,
        label: 'Completed',
        value: '${data.completedGoals}',
      ),
    ];

    return _CardSurface(
      gradient: AppTheme.savingsGradientFor(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              _IconBox(
                icon: Icons.savings_outlined,
                color: isDark
                    ? AppTheme.primaryBright
                    : AppTheme.primaryDark,
                size: 46,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Savings & Goals',
                      style: TextStyle(
                        color: _text(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Your savings progress at a glance.',
                      style: TextStyle(
                        color: _secondary(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onManage,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.arrow_forward,
                  color: AppTheme.primaryFor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final itemWidth = (constraints.maxWidth - spacing) / 2;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final metric in metrics)
                    SizedBox(
                      width: itemWidth,
                      child: metric,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SavingsMetric extends StatelessWidget {
  const _SavingsMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppTheme.cardElevated.withValues(alpha: .65)
            : Colors.white.withValues(alpha: .78),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _border(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppTheme.primaryFor(context),
            size: 23,
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _secondary(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: _text(context),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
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
                  color: const Color(0xFF31516A).withValues(alpha: .06),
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
  const _SectionTitle({
    required this.title,
    this.trailing,
    this.action,
    this.onAction,
  });

  final String title;
  final String? trailing;
  final String? action;
  final VoidCallback? onAction;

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
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryFor(context),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward, size: 15),
              ],
            ),
          ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              color: _secondary(context),
              fontSize: 13,
            ),
          ),
      ],
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
    this.size = 48,
    this.background,
  });

  final IconData icon;
  final Color color;
  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: color.withValues(alpha: .12),
        ),
      ),
      child: Icon(
        icon,
        color: color,
        size: size * .52,
      ),
    );
  }
}

// ============================================================
// DECORATIONS
// ============================================================

class _WaveDecoration extends StatelessWidget {
  const _WaveDecoration({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(250, 100),
      painter: _WavePainter(color),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .72)
      ..cubicTo(
        size.width * .25,
        size.height * .3,
        size.width * .4,
        size.height * .95,
        size.width * .65,
        size.height * .45,
      )
      ..cubicTo(
        size.width * .82,
        size.height * .08,
        size.width * .92,
        size.height * .45,
        size.width,
        size.height * .2,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

// ============================================================
// DONUT CHART
// ============================================================

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 10;

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13;

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 13;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.track != track;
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
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.warning.withValues(alpha: .35),
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: _secondary(context),
          fontSize: 13,
        ),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: _secondary(context),
              size: 42,
            ),
            const SizedBox(height: 14),
            Text(
              'Could not load your financial overview',
              textAlign: TextAlign.center,
              style: TextStyle(color: _text(context)),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondary(context)),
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

Color _muted(BuildContext context) {
  return AppTheme.isDark(context)
      ? AppTheme.textMuted
      : AppTheme.lightTextMuted;
}

Color _surface(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color _border(BuildContext context) {
  return AppTheme.isDark(context)
      ? AppTheme.border
      : AppTheme.lightBorder;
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
