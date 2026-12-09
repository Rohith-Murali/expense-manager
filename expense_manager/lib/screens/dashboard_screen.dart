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
    final theme = Theme.of(context);
    final overview = _overview;

    if (_isLoading && overview == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && overview == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(
                'Could not load your financial overview',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _loadOverview,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final data = overview!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: RefreshIndicator(
          onRefresh: _loadOverview,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              _DashboardHeading(name: widget.userName),
              if (_error != null) ...[
                const SizedBox(height: 16),
                _Notice(
                  message: 'Dashboard refresh failed: $_error',
                  color: const Color(0xFFFEF2F2),
                  textColor: const Color(0xFFB91C1C),
                ),
              ],
              if (data.warnings.isNotEmpty) ...[
                const SizedBox(height: 16),
                _Notice(
                  message: data.warnings.join(' '),
                  color: const Color(0xFFFFFBEB),
                  textColor: const Color(0xFF92400E),
                ),
              ],
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final metrics = [
                    _MetricCard(
                      title: 'Current balance',
                      value: _formatRupees(data.totalBalance),
                      caption:
                          'Across ${data.accounts.length} ${data.accounts.length == 1 ? 'account' : 'accounts'}',
                      icon: Icons.account_balance_wallet_outlined,
                      highlight: true,
                      onAction: () => widget.onNavigate('Accounts'),
                    ),
                    _MetricCard(
                      title: 'Income this month',
                      value: _formatRupees(data.monthlyIncome),
                      caption: '',
                      icon: Icons.south_west,
                      iconColor: const Color(0xFF10B981),
                    ),
                    _MetricCard(
                      title: 'Expenses this month',
                      value: _formatRupees(data.monthlyExpenses),
                      caption: '',
                      icon: Icons.north_east,
                      iconColor: const Color(0xFFEF4444),
                    ),
                  ];

                  if (constraints.maxWidth >= 900) {
                    return SizedBox(
                      height: 210,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 6, child: metrics[0]),
                          const SizedBox(width: 16),
                          Expanded(flex: 5, child: metrics[1]),
                          const SizedBox(width: 16),
                          Expanded(flex: 5, child: metrics[2]),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      SizedBox(height: 142, child: metrics[0]),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 100,
                        child: Row(
                          children: [
                            Expanded(child: metrics[1]),
                            const SizedBox(width: 12),
                            Expanded(child: metrics[2]),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              _MonthlyOverview(data: data),
              const SizedBox(height: 16),
              _buildAccountsSection(data),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Upcoming obligations',
                subtitle: 'Known card dues and recurring items',
                leading: const Icon(Icons.calendar_month_outlined),
                child: data.obligations.isEmpty
                    ? const _EmptySection(
                        message: 'No upcoming dated obligations found.',
                      )
                    : Column(
                        children: [
                          for (
                            var index = 0;
                            index < data.obligations.length;
                            index++
                          ) ...[
                            _ObligationTile(item: data.obligations[index]),
                            if (index != data.obligations.length - 1)
                              const SizedBox(height: 8),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              _buildSavingsSection(data),
              const SizedBox(height: 14),
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSavingsSection(DashboardOverview data) {
    final theme = Theme.of(context);
    return _SectionCard(
      title: 'Savings & goals',
      subtitle: 'Progress across your savings buckets and active goals.',
      leading: const Icon(Icons.savings_outlined, color: AppTheme.primaryDark),
      trailing: TextButton(
        onPressed: () => widget.onNavigate('Savings'),
        child: const Text('Manage savings'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 4 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: columns == 4 ? 1.8 : 1.4,
                children: [
                  _SavingsStat(
                    title: 'Total saved',
                    value: _formatRupees(data.totalSaved),
                  ),
                  _SavingsStat(
                    title: 'Savings buckets',
                    value: '${data.bucketCount}',
                  ),
                  _SavingsStat(
                    title: 'Active goals',
                    value: '${data.goalCount}',
                  ),
                  _SavingsStat(
                    title: 'Completed goals',
                    value: '${data.completedGoals}',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final buckets = _buildBucketList(data.buckets);
              final goals = _buildGoalList(data.goals);
              if (constraints.maxWidth < 650) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Subsection(title: 'Buckets', child: buckets),
                    const SizedBox(height: 18),
                    _Subsection(title: 'Goal progress', child: goals),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Subsection(title: 'Buckets', child: buckets),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _Subsection(title: 'Goal progress', child: goals),
                  ),
                ],
              );
            },
          ),
          if (data.buckets.isEmpty && data.goals.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                'Create a savings bucket or goal to start tracking progress.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBucketList(List<SavingsBucketSummary> buckets) {
    if (buckets.isEmpty) {
      return const _EmptySection(message: 'No active savings buckets yet.');
    }
    return Column(
      children: [
        for (final bucket in buckets)
          _NameValueTile(
            name: bucket.name,
            value: _formatRupees(bucket.balance),
          ),
      ],
    );
  }

  Widget _buildGoalList(List<SavingsGoalSummary> goals) {
    if (goals.isEmpty) {
      return const _EmptySection(message: 'No active savings goals yet.');
    }
    return Column(
      children: [
        for (final goal in goals)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _GoalTile(goal: goal),
          ),
      ],
    );
  }

  Widget _buildAccountsSection(DashboardOverview data) {
    final theme = Theme.of(context);
    return _SectionCard(
      title: 'My accounts',
      subtitle:
          '${data.accounts.length} ${data.accounts.length == 1 ? 'account' : 'accounts'}',
      leading: const Icon(Icons.account_balance_outlined),
      trailing: TextButton.icon(
        onPressed: () => widget.onNavigate('Accounts'),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add account'),
      ),
      child: data.accounts.isEmpty
          ? const _EmptySection(
              message:
                  'No accounts yet. Add an account to see your balances here.',
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 650 ? 3 : 1;
                return GridView.builder(
                  itemCount: data.accounts.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: columns == 1 ? 2.4 : 2.7,
                  ),
                  itemBuilder: (context, index) {
                    final account = data.accounts[index];
                    return Card(
                      margin: EdgeInsets.zero,
                      color: theme.colorScheme.surface,
                      elevation: theme.brightness == Brightness.dark ? 0 : 1,
                      shadowColor: const Color(0xFF0F172A)
                          .withValues(alpha: 0.06),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onNavigate('Accounts'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppTheme.primary.withValues(
                                  alpha: theme.brightness == Brightness.dark
                                      ? 0.16
                                      : 0.1,
                                ),
                                child: Icon(
                                  account.type == 'CREDIT_CARD'
                                      ? Icons.credit_card
                                      : Icons.account_balance_wallet_outlined,
                                  color: AppTheme.primaryDark,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      account.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _accountTypeLabel(account.type),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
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
                                    _formatRupees(account.balance),
                                    style: const TextStyle(
                                      color: AppTheme.primaryDark,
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
                  },
                );
              },
            ),
    );
  }

  static String _accountTypeLabel(String type) {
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
}

class _DashboardHeading extends StatelessWidget {
  const _DashboardHeading({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: theme.colorScheme.onSurface,
            ),
            children: [
              const TextSpan(text: 'Welcome back, '),
              TextSpan(
                text: name.isEmpty ? 'there' : name,
                style: const TextStyle(color: AppTheme.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'A clear view of your money this month.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MonthlyOverview extends StatelessWidget {
  const _MonthlyOverview({required this.data});

  final DashboardOverview data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budget = data.monthlyBudget;
    final spentRatio = budget <= 0
        ? 0.0
        : (data.monthlyExpenses / budget).clamp(0.0, 1.0).toDouble();
    final spentPercent = budget <= 0
        ? 0
        : (data.monthlyExpenses / budget * 100).round();
    final remaining = (budget - data.monthlyExpenses)
        .clamp(0.0, double.infinity)
        .toDouble();

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Monthly overview',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  DateFormat('MMM yyyy', 'en_IN').format(DateTime.now()),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: spentRatio,
                          strokeWidth: 10,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          color: AppTheme.primary,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$spentPercent%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Spent',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 1,
                  height: 92,
                  color: theme.colorScheme.outlineVariant,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [
                      _OverviewValue(
                        label: 'Income',
                        value: _formatRupees(data.monthlyIncome),
                        color: const Color(0xFF34D399),
                      ),
                      _OverviewValue(
                        label: 'Expenses',
                        value: _formatRupees(data.monthlyExpenses),
                        color: const Color(0xFFFB7185),
                      ),
                      _OverviewValue(
                        label: 'Remaining',
                        value: _formatRupees(remaining),
                        color: const Color(0xFF38BDF8),
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewValue extends StatelessWidget {
  const _OverviewValue({
    required this.label,
    required this.value,
    required this.color,
    this.isLast = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.65,
                  ),
                ),
              ),
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.caption,
    required this.icon,
    this.highlight = false,
    this.iconColor,
    this.onAction,
  });

  final String title;
  final String value;
  final String caption;
  final IconData icon;
  final bool highlight;
  final Color? iconColor;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (highlight) {
      return Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF07585C), Color(0xFF10374C), Color(0xFF10243A)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primary),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -50,
              right: -34,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              top: 58,
              right: 56,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _MetricIcon(icon: icon, color: Colors.white),
                    ],
                  ),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.76),
                    ),
                  ),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: Size.zero,
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Manage accounts',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white70,
                            decorationThickness: 1.5,
                          ),
                        ),
                        SizedBox(width: 7),
                        Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final accent = iconColor ?? AppTheme.primaryDark;
    final valueAccent = Color.lerp(
      accent,
      theme.brightness == Brightness.dark ? Colors.white : Colors.black,
      theme.brightness == Brightness.dark ? 0.24 : 0.2,
    )!;
    final iconBackground = accent.withValues(
      alpha: theme.brightness == Brightness.dark ? 0.18 : 0.1,
    );
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      elevation: theme.brightness == Brightness.dark ? 0 : 1,
      shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: valueAccent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _MetricIcon(
                  icon: icon,
                  color: accent,
                  background: iconBackground,
                  size: 36,
                ),
              ],
            ),
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.8,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricIcon extends StatelessWidget {
  const _MetricIcon({
    required this.icon,
    required this.color,
    this.background,
    this.size = 46,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: size * 0.48, color: color),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget leading;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      elevation: theme.brightness == Brightness.dark ? 0 : 1,
      shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final heading = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
                final headingRow = Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(
                          alpha: theme.brightness == Brightness.dark
                              ? 0.16
                              : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconTheme(
                        data: const IconThemeData(
                          size: 20,
                          color: AppTheme.primaryDark,
                        ),
                        child: leading,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: heading),
                  ],
                );

                if (trailing == null) return headingRow;
                if (constraints.maxWidth < 400) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      headingRow,
                      Align(alignment: Alignment.centerRight, child: trailing),
                    ],
                  );
                }
                return Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(
                          alpha: theme.brightness == Brightness.dark
                              ? 0.16
                              : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconTheme(
                        data: const IconThemeData(
                          size: 20,
                          color: AppTheme.primaryDark,
                        ),
                        child: leading,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: heading),
                    trailing!,
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _ObligationTile extends StatelessWidget {
  const _ObligationTile({required this.item});

  final DashboardObligation item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.16 : 0.1,
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              item.dueDate == null ? Icons.repeat : Icons.credit_card_outlined,
              size: 18,
              color: AppTheme.primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  item.isEstimated
                      ? '${item.subtitle} · estimated'
                      : item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                _formatRupees(item.amount),
                style: const TextStyle(
                  color: AppTheme.primaryDark,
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

class _SavingsStat extends StatelessWidget {
  const _SavingsStat({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? theme.colorScheme.surfaceContainerHighest
            : const Color(0xFFE6FFFB),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Subsection extends StatelessWidget {
  const _Subsection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        child,
      ],
    );
  }
}

class _NameValueTile extends StatelessWidget {
  const _NameValueTile({required this.name, required this.value});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: const TextStyle(
                  color: AppTheme.primaryDark,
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

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.goal});

  final SavingsGoalSummary goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = goal.progressPercent.clamp(0, 100).toDouble() / 100;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.16 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${goal.progressPercent.round()}%',
                  style: const TextStyle(
                    color: AppTheme.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatRupees(goal.currentAmount)} of ${_formatRupees(goal.targetAmount)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? theme.colorScheme.surfaceContainerHighest
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.message,
    required this.color,
    required this.textColor,
  });

  final String message;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Color.lerp(color, const Color(0xFF0F172A), 0.65)
            : color,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: textColor.withValues(alpha: 0.2)),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isDark ? Color.lerp(textColor, Colors.white, 0.25) : textColor,
        ),
      ),
    );
  }
}

String _formatRupees(double value) {
  return '₹${NumberFormat('#,##,##0.##', 'en_IN').format(value)}';
}
