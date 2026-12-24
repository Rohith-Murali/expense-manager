import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/analytics_service.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({
    required this.account,
    required this.onBack,
    this.appLayoutBuilder,
    super.key,
  });
  final DashboardAccount account;
  final VoidCallback onBack;
  final Widget Function(Widget child)? appLayoutBuilder;
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsOverview? _data;
  DateTime _period = DateTime(DateTime.now().year, DateTime.now().month);
  bool _yearly = false, _loading = true;
  String? _error;
  String _metric = 'expense';
  String? _expandedDonut;
  final Set<String> _expanded = {};
  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AnalyticsService.instance.loadOverview(
        widget.account,
        _period,
        _yearly,
      );
      if (mounted) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  void _move(int delta) {
    setState(() {
      _period = _yearly
          ? DateTime(_period.year + delta, _period.month)
          : DateTime(_period.year, _period.month + delta);
      _expanded.clear();
    });
    _load();
  }

  double _value(String key) => _data?.summary[key] ?? 0;
  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppTheme.isDark(context)
            ? const [Color(0xFF1A4052), Color(0xFF123044), Color(0xFF0C2034)]
            : const [Color(0xFFFFFFFF), Color(0xFFE4FAF6), Color(0xFFE5F1FA)],
        stops: const [0, .55, 1],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: AppTheme.primaryFor(context).withValues(alpha: .35),
      ),
      boxShadow: [
        BoxShadow(
          color: AppTheme.primaryFor(context).withValues(
            alpha: Theme.of(context).brightness == Brightness.dark ? .18 : .10,
          ),
          blurRadius: 18,
          spreadRadius: 1,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Could not load analytics'),
            Text(_error!, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    final data = _data!;
    final income = _value('income.total');
    final expense = _value('expense.total');
    final net = _value('netCashflow');
    final savings = _value('savings.net');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Row(
            children: [
              CompactBackButton(
                onPressed: widget.onBack,
                tooltip: 'Back to ${widget.account.name}',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Analytics',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      widget.account.name,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _periodSelector(),
          const SizedBox(height: 18),
          _sectionTitle('Overview', Icons.bar_chart_outlined),
          const SizedBox(height: 8),
          _overview(income, expense, net, savings),
          const SizedBox(height: 18),
          _sectionTitle('Trends', Icons.show_chart),
          const SizedBox(height: 8),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _segmented(
                  ['income', 'expense', 'savings'],
                  _metric,
                  (v) => setState(() => _metric = v),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 190,
                  child: Column(
                    children: [
                      Expanded(
                        child: CustomPaint(
                          painter: _TrendPainter(
                            data.trends,
                            _metric,
                            AppTheme.primaryFor(context),
                            Theme.of(context).colorScheme.outlineVariant,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      _trendLabels(data.trends),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_money.format(_value('$_metric.total'))} this period',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('Category analytics', Icons.layers_outlined),
          const SizedBox(height: 8),
          _categoryDonutAnalytics(data),
          if (_expandedDonut == 'category')
            _donutSummary('Category spending', _categoryDonutItems(data)),
          const SizedBox(height: 18),
          _sectionTitle('Payment mode analytics', Icons.payments_outlined),
          const SizedBox(height: 8),
          _paymentDonutAnalytics(data),
          if (_expandedDonut == 'payment')
            _donutSummary('Payment mode spending', _paymentDonutItems(data)),
          const SizedBox(height: 18),
          _sectionTitle(
            'Budget analytics',
            Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: 8),
          _budgetAnalytics(data),
          const SizedBox(height: 18),
          _sectionTitle('Actionable insights', Icons.lightbulb_outline),
          const SizedBox(height: 8),
          ...data.insights.map(_insight),
        ],
      ),
    );
  }

  Widget _periodSelector() => _card(
    Column(
      children: [
        Row(
          children: [
            Expanded(child: _periodTab('Monthly', !_yearly)),
            const SizedBox(width: 8),
            Expanded(child: _periodTab('Yearly', _yearly)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _periodArrow(Icons.chevron_left, () => _move(-1)),
            Expanded(
              child: Text(
                _yearly
                    ? '${_period.year}'
                    : DateFormat('MMMM yyyy').format(_period),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            _periodArrow(Icons.chevron_right, () => _move(1)),
          ],
        ),
      ],
    ),
  );

  Widget _periodTab(String label, bool selected) => InkWell(
    onTap: () {
      if (selected) return;
      setState(() => _yearly = label == 'Yearly');
      _load();
    },
    borderRadius: BorderRadius.circular(12),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? AppTheme.primaryFor(context).withValues(alpha: .18)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppTheme.primaryFor(context) : Colors.transparent,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected
              ? AppTheme.primaryFor(context)
              : Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  Widget _periodArrow(IconData icon, VoidCallback onPressed) => IconButton(
    onPressed: onPressed,
    style: IconButton.styleFrom(
      side: BorderSide(
        color: AppTheme.primaryFor(context).withValues(alpha: .45),
      ),
      shape: const CircleBorder(),
    ),
    icon: Icon(icon, color: AppTheme.primaryFor(context)),
  );
  Widget _overview(double income, double expense, double net, double savings) =>
      _card(
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _stat(
                    'Income',
                    income,
                    Icons.arrow_downward,
                    AppTheme.incomeFor(context),
                    'income.total',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    'Expenses',
                    expense,
                    Icons.arrow_upward,
                    AppTheme.expenseFor(context),
                    'expense.total',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _stat(
                    'Net',
                    net,
                    Icons.balance,
                    AppTheme.transferFor(context),
                    'netCashflow',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    'Savings',
                    savings,
                    Icons.savings_outlined,
                    AppTheme.primaryFor(context),
                    'savings.net',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
  Widget _stat(
    String label,
    double amount,
    IconData icon,
    Color color,
    String key,
  ) {
    final current = _data?.summary[key] ?? amount;
    final previous = _data?.comparison[key] ?? 0;
    final change = previous > 0 ? (current - previous) / previous * 100 : 0;
    return SizedBox(
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: color.withValues(alpha: .14),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(
                  _money.format(amount),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (previous > 0)
                  Text(
                    '${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: change >= 0
                          ? AppTheme.incomeFor(context)
                          : AppTheme.expenseFor(context),
                      fontSize: 11,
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

  Widget _trendLabels(List<AnalyticsTrend> rows) {
    if (rows.isEmpty) return const SizedBox(height: 16);
    final labels = rows.length <= 6
        ? rows
        : [rows.first, rows[rows.length ~/ 2], rows.last];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: labels
          .map(
            (row) => Text(
              _trendLabel(row.date),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
          .toList(),
    );
  }

  String _trendLabel(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return value.length == 7
        ? DateFormat('MMM').format(date)
        : DateFormat('d MMM').format(date);
  }



  Widget _categoryDonutAnalytics(AnalyticsOverview data) {
    final rows =
        data.categories
            .where((c) => c.type == 'expense' && c.total > 0)
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));
    return _card(
      rows.isEmpty
          ? const Text('No expense categories for this period.')
          : _donutBreakdown(
              rows.take(6).toList(),
              (c) => c.name,
              (c) => c.total,
              (c) => _parseColor(c.color),
              'Total spend',
              _showCategoryDetails,
              () => setState(
                () => _expandedDonut = _expandedDonut == 'category'
                    ? null
                    : 'category',
              ),
            ),
    );
  }

  Widget _paymentDonutAnalytics(AnalyticsOverview data) {
    final rows = data.paymentTypes.where((p) => p.total > 0).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return _card(
      rows.isEmpty
          ? const Text('No payment mode activity for this period.')
          : _donutBreakdown(
              rows,
              (p) => p.name,
              (p) => p.total,
              _paymentModeColor,
              'Expenses',
              null,
              () => setState(
                () => _expandedDonut = _expandedDonut == 'payment'
                    ? null
                    : 'payment',
              ),
            ),
    );
  }

  Widget _donutBreakdown<T>(
    List<T> rows,
    String Function(T) label,
    double Function(T) amount,
    Color Function(T) color,
    String centerLabel,
    ValueChanged<T>? onTap,
    VoidCallback? onChartTap,
  ) {
    final total = rows.fold<double>(0, (sum, row) => sum + amount(row));
    return Row(
      children: [
        GestureDetector(
          onTap: onChartTap,
          child: SizedBox(
            width: 120,
            height: 120,
            child: CustomPaint(
              painter: _DonutPainter(
                rows.map(amount).toList(),
                rows.map(color).toList(),
                _money.format(total),
                centerLabel,
                Theme.of(context).colorScheme.onSurface,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows.map((row) {
              final percent = total <= 0 ? 0 : amount(row) / total * 100;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: InkWell(
                  onTap: onTap == null ? null : () => onTap(row),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: color(row),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          label(row),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        _money.format(amount(row)),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${percent.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  List<_DonutSummaryItem> _categoryDonutItems(AnalyticsOverview data) {
    final rows =
        data.categories
            .where((c) => c.type == 'expense' && c.total > 0)
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));
    return rows
        .map((c) => _DonutSummaryItem(c.name, c.total, _parseColor(c.color)))
        .toList();
  }

  List<_DonutSummaryItem> _paymentDonutItems(AnalyticsOverview data) {
    final rows = data.paymentTypes.where((p) => p.total > 0).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return rows
        .map((p) => _DonutSummaryItem(p.name, p.total, _paymentModeColor(p)))
        .toList();
  }

  Widget _donutSummary(String title, List<_DonutSummaryItem> items) {
    final total = items.fold<double>(0, (sum, item) => sum + item.amount);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Collapse summary',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _expandedDonut = null),
                  icon: const Icon(Icons.expand_less),
                ),
              ],
            ),
            Text(
              '${_money.format(total)} total · ${items.length} segments',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            ...items.map((item) {
              final percent = total <= 0 ? 0 : item.amount / total * 100;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: item.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      _money.format(item.amount),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${percent.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _budgetAnalytics(AnalyticsOverview data) {
    final rows =
        data.categories
            .where(
              (c) => c.type == 'expense' && (c.total > 0 || c.budget != null),
            )
            .toList()
          ..sort((a, b) => b.percentUsed.compareTo(a.percentUsed));
    final budget = rows.fold<double>(0, (s, c) => s + (c.budget ?? 0));
    final spent = rows.fold<double>(0, (s, c) => s + c.total);
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Overall budget', style: Theme.of(context).textTheme.titleSmall),
          Text(
            '${_money.format(spent)} / ${_money.format(budget)}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            '${_money.format(math.max(0, budget - spent))} remaining · ${budget <= 0 ? 0 : (spent / budget * 100).toStringAsFixed(0)}% used',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: budget <= 0 ? 0 : math.min(1, spent / budget),
            color: AppTheme.primaryFor(context),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 8),
          ...rows.take(8).map((c) => _budgetRow(c)),
        ],
      ),
    );
  }

  Widget _budgetRow(AnalyticsCategory c) {
    final open = _expanded.contains(c.id);
    final color = c.budget == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : c.percentUsed >= 100
        ? AppTheme.expenseFor(context)
        : c.percentUsed >= 80
        ? AppTheme.warning
        : AppTheme.incomeFor(context);
    return Column(
      children: [
        InkWell(
          onTap: () => setState(
            () => open ? _expanded.remove(c.id) : _expanded.add(c.id),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Icon(_icon(c.icon), color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        c.budget == null
                            ? '${_money.format(c.total)} spent · No budget set'
                            : '${_money.format(c.total)} / ${_money.format(c.budget)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      if (c.budget != null)
                        LinearProgressIndicator(
                          value: math.min(1, c.percentUsed / 100),
                          color: color,
                        )
                      else
                        LinearProgressIndicator(
                          value: 0,
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  c.budget == null
                      ? '—'
                      : '${c.percentUsed.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                Icon(open ? Icons.expand_less : Icons.chevron_right, size: 18),
              ],
            ),
          ),
        ),
        if (open)
          ...c.subcategories.map(
            (s) => Padding(
              padding: const EdgeInsets.only(left: 30, bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.name,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    _money.format(s.total),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _insight(AnalyticsInsight insight) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openInsight(insight),
      child: _card(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              insight.kind == 'warning'
                  ? Icons.warning_amber_rounded
                  : Icons.lightbulb_outline,
              color: insight.kind == 'warning'
                  ? AppTheme.warning
                  : AppTheme.primaryFor(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    insight.detail,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _openInsight(AnalyticsInsight insight) {
    final matches = insight.categoryId == null
        ? const <AnalyticsCategory>[]
        : _data!.categories
              .where((item) => item.id == insight.categoryId)
              .toList();
    final category = matches.isEmpty ? null : matches.first;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              insight.title,
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              insight.detail,
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            if (category != null) ...[
              const SizedBox(height: 12),
              Text(
                '${category.name}: ${_money.format(category.total)} spent',
                style: Theme.of(sheetContext).textTheme.labelLarge,
              ),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryDetails(AnalyticsCategory category) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category.name,
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              '${_money.format(category.total)} spent',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            if (category.subcategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Subcategories',
                style: Theme.of(sheetContext).textTheme.titleSmall,
              ),
              ...category.subcategories
                  .take(5)
                  .map(
                    (item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(item.name),
                      trailing: Text(_money.format(item.total)),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) => Row(
    children: [
      Icon(icon, color: AppTheme.primaryFor(context), size: 20),
      const SizedBox(width: 7),
      Text(title, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
  Widget _segmented(
    List<String> labels,
    String selected,
    ValueChanged<String> onChanged,
  ) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surfaceContainerHighest,
            Theme.of(context).colorScheme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: labels.map((label) {
          final active = label == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(label),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active
                      ? AppTheme.primaryFor(context)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  label[0].toUpperCase() + label.substring(1),
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _paymentModeColor(AnalyticsPaymentType payment) {
    final name = payment.name.toLowerCase();
    if (name.contains('credit') || name.contains('card')) {
      return const Color(0xFF8B5CF6);
    }
    if (name.contains('upi')) return AppTheme.cyan;
    if (name.contains('bank') || name.contains('transfer')) {
      return AppTheme.transferFor(context);
    }
    if (name.contains('cash')) return AppTheme.warning;
    if (name.contains('wallet')) return AppTheme.primaryFor(context);
    return AppTheme.expenseFor(context);
  }

  Color _parseColor(String value) {
    var hex = value.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.tryParse(hex, radix: 16) ?? AppTheme.primary.toARGB32());
  }

  IconData _icon(String value) => value.contains('food')
      ? Icons.restaurant
      : value.contains('transport')
      ? Icons.directions_car
      : value.contains('rent')
      ? Icons.home_outlined
      : Icons.category_outlined;
}

extension on BorderSide {
}

class _DonutSummaryItem {
  const _DonutSummaryItem(this.label, this.amount, this.color);
  final String label;
  final double amount;
  final Color color;
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(
    this.values,
    this.colors,
    this.totalLabel,
    this.centerLabel,
    this.textColor,
  );
  final List<double> values;
  final List<Color> colors;
  final String totalLabel, centerLabel;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = total <= 0 ? 0.0 : values[i] / total * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        Paint()
          ..color = colors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
    final painter = TextPainter(
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    painter.text = TextSpan(
      text: totalLabel,
      style: TextStyle(
        color: textColor,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
    painter.layout(maxWidth: size.width);
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - 14),
    );
    painter.text = TextSpan(
      text: centerLabel,
      style: TextStyle(color: textColor.withValues(alpha: .7), fontSize: 9),
    );
    painter.layout(maxWidth: size.width);
    painter.paint(canvas, Offset(center.dx - painter.width / 2, center.dy + 3));
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.values != values || old.colors != colors;
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.rows, this.metric, this.line, this.grid);
  final List<AnalyticsTrend> rows;
  final String metric;
  final Color line, grid;
  @override
  void paint(Canvas canvas, Size size) {
    final values = rows
        .map(
          (r) => metric == 'income'
              ? r.income
              : metric == 'savings'
              ? r.savings
              : r.expense,
        )
        .toList();
    final max = values.isEmpty ? 1.0 : math.max(1.0, values.reduce(math.max));
    final p = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 4),
        Offset(size.width, size.height * i / 4),
        p,
      );
    }
    if (values.isEmpty) return;
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      points.add(
        Offset(
          values.length == 1
              ? size.width / 2
              : size.width * i / (values.length - 1),
          size.height - values[i] / max * size.height * .85 - 8,
        ),
      );
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final area = Path()
      ..moveTo(points.first.dx, size.height)
      ..lineTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      area.lineTo(point.dx, point.dy);
    }
    area.lineTo(points.last.dx, size.height);
    area.close();
    canvas.drawPath(
      area,
      Paint()
        ..color = line.withValues(alpha: .12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        i == points.length - 1 ? 5 : 3.5,
        Paint()..color = line,
      );
      if (i == points.length - 1) {
        canvas.drawCircle(points[i], 2, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.rows != rows || old.metric != metric;
}
