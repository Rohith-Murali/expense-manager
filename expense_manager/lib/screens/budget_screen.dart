import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/budget_service.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';
import '../widgets/transaction_card.dart';
import 'transaction_detail_screen.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({
    required this.account,
    required this.onBack,
    this.loadSnapshot,
    this.loadTransactions,
    this.loadPeriods,
    this.loadCategoryHistory,
    this.appLayoutBuilder,
    super.key,
  });

  final DashboardAccount account;
  final VoidCallback onBack;
  final Future<BudgetSnapshot> Function(
    DashboardAccount account,
    DateTime period,
  )?
  loadSnapshot;
  final Future<List<AccountTransaction>> Function(
    DashboardAccount account,
    DateTime period,
  )?
  loadTransactions;
  final Future<List<BudgetPeriod>> Function(String accountId)? loadPeriods;
  final Future<List<BudgetCategoryPeriod>> Function({
    required String accountId,
    required String categoryId,
  })?
  loadCategoryHistory;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  BudgetSnapshot? _snapshot;
  DateTime _period = DateTime(DateTime.now().year, DateTime.now().month);
  final Set<String> _expandedCategories = {};
  String? _error;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  Future<void> _loadSnapshot() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final loader = widget.loadSnapshot ?? BudgetService.instance.loadSnapshot;
      final snapshot = await loader(widget.account, _period);
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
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

  void _changePeriod(int offset) {
    setState(() {
      _period = DateTime(_period.year, _period.month + offset);
      _expandedCategories.clear();
    });
    _loadSnapshot();
  }

  Future<void> _openCategoryHistory(BudgetCategory category) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _CategoryBudgetHistoryScreen(
          account: widget.account,
          category: category,
          loadCategoryHistory: widget.loadCategoryHistory,
          loadTransactions: widget.loadTransactions,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (updated == true && mounted) await _loadSnapshot();
  }

  void _toggleCategoryExpansion(String categoryId) {
    setState(() {
      if (!_expandedCategories.add(categoryId)) {
        _expandedCategories.remove(categoryId);
      }
    });
  }

  Future<void> _editMonthlyBudget() async {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final value = await _showAmountDialog(
      title: 'Monthly budget',
      initialAmount: snapshot.monthlyAmount,
      mustBePositive: true,
    );
    if (value == null) return;
    if (value.amount < snapshot.allocated) {
      _showMessage(
        'Monthly budget cannot be less than allocated category budgets '
        '${_rupees(snapshot.allocated)}.',
      );
      return;
    }
    await _mutate(
      () => BudgetService.instance.saveMonthlyBudget(
        widget.account.id,
        _period,
        value.amount,
      ),
      successMessage: 'Monthly budget saved.',
    );
  }

  Future<void> _editCategoryBudget([BudgetCategory? category]) async {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final candidates = category == null
        ? snapshot.categories.where((item) => item.budgetId == null).toList()
        : <BudgetCategory>[category];
    if (candidates.isEmpty) {
      _showMessage('Every category already has a budget.');
      return;
    }
    final selectedCategory =
        category ?? await _showCategoryBudgetPicker(candidates);
    if (selectedCategory == null) return;
    final value = await _showAmountDialog(
      title: category == null ? 'Add category budget' : 'Edit budget',
      initialAmount: selectedCategory.amount,
    );
    if (value == null) return;
    if (snapshot.monthlyAmount <= 0) {
      _showMessage('Set a monthly budget before adding category budgets.');
      return;
    }
    final childTotal = selectedCategory.subcategories.fold<double>(
      0,
      (total, subcategory) => total + subcategory.amount,
    );
    if (childTotal > value.amount) {
      _showMessage(
        'Category budget cannot be less than its subcategory budgets '
        '${_rupees(childTotal)}.',
      );
      return;
    }
    final proposedTotal =
        snapshot.allocated -
        selectedCategory.categoryBudgetAmount +
        value.amount;
    if (proposedTotal > snapshot.monthlyAmount) {
      _showMessage(
        'Category budgets ${_rupees(proposedTotal)} exceed the monthly budget '
        '${_rupees(snapshot.monthlyAmount)}.',
      );
      return;
    }
    await _mutate(
      () => BudgetService.instance.saveCategoryBudget(
        accountId: widget.account.id,
        categoryId: selectedCategory.id,
        period: _period,
        amount: value.amount,
        budgetId: selectedCategory.budgetId,
      ),
      successMessage: category == null ? 'Budget added.' : 'Budget updated.',
    );
  }

  Future<BudgetCategory?> _showCategoryBudgetPicker(
    List<BudgetCategory> categories,
  ) {
    return showDialog<BudgetCategory>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a category'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final category in categories)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, category),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editSubcategoryBudget(
    BudgetCategory category,
    BudgetSubcategory subcategory,
  ) async {
    if (category.budgetId == null) {
      _showMessage('Set a category budget before adding subcategory budgets.');
      return;
    }
    final value = await _showAmountDialog(
      title: subcategory.budgetId == null
          ? 'Add ${subcategory.name} budget'
          : 'Edit ${subcategory.name} budget',
      initialAmount: subcategory.amount,
    );
    if (value == null) return;
    final proposedSubcategoryTotal =
        category.subcategories.fold<double>(
          0,
          (total, item) =>
              total + (item.id == subcategory.id ? 0 : item.amount),
        ) +
        value.amount;
    if (proposedSubcategoryTotal > category.amount) {
      _showMessage(
        'Subcategory budgets ${_rupees(proposedSubcategoryTotal)} exceed the '
        'category budget ${_rupees(category.amount)}.',
      );
      return;
    }
    await _mutate(
      () => BudgetService.instance.saveSubcategoryBudget(
        accountId: widget.account.id,
        categoryId: category.id,
        subcategoryId: subcategory.id,
        period: _period,
        amount: value.amount,
        budgetId: subcategory.budgetId,
      ),
      successMessage: 'Subcategory budget updated.',
    );
  }

  Future<void> _deleteCategoryBudget(BudgetCategory category) async {
    final budgetId = category.budgetId;
    if (budgetId == null) return;
    final childBudgetCount = category.subcategories
        .where((subcategory) => subcategory.budgetId != null)
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category budget?'),
        content: Text(
          childBudgetCount == 0
              ? 'Remove the budget for ${category.name}?'
              : 'Removing the budget for ${category.name} will also delete '
                    '$childBudgetCount subcategory '
                    '${childBudgetCount == 1 ? 'budget' : 'budgets'}. '
                    'This cannot be undone.',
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
    if (confirmed != true) return;
    await _mutate(
      () => BudgetService.instance.deleteCategoryBudget(
        widget.account.id,
        category,
      ),
      successMessage: 'Category and subcategory budgets deleted.',
      failureMessage:
          'Could not delete all related budgets. Some may already be removed; '
          'the budget list was refreshed',
      refreshOnFailure: true,
    );
  }

  Future<void> _deleteBudget(String? budgetId, String label) async {
    if (budgetId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete budget?'),
        content: Text('Remove the budget for $label?'),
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
    if (confirmed != true) return;
    await _mutate(
      () => BudgetService.instance.deleteBudget(widget.account.id, budgetId),
      successMessage: 'Budget deleted.',
    );
  }

  Future<void> _copyBudget() async {
    setState(() => _isSaving = true);
    try {
      final loadPeriods =
          widget.loadPeriods ?? BudgetService.instance.loadPeriods;
      final periods = await loadPeriods(widget.account.id);
      if (!mounted) return;
      setState(() => _isSaving = false);
      final source = await _showPeriodDialog(periods);
      if (source == null || !mounted) return;
      setState(() => _isSaving = true);
      var result = await BudgetService.instance.copyBudget(
        accountId: widget.account.id,
        source: source,
        target: _period,
      );
      if (result['requiresRewrite'] == true) {
        if (!mounted) return;
        final confirmed = await _confirmBudgetRewrite(result);
        if (confirmed != true || !mounted) return;
        result = await BudgetService.instance.copyBudget(
          accountId: widget.account.id,
          source: source,
          target: _period,
          overwrite: true,
        );
      }
      if (!mounted) return;
      await _loadSnapshot();
      if (!mounted) return;
      _showMessage(
        '${_number(result['copiedCount']).toInt()} category budget(s) and '
        'monthly total copied.',
      );
    } on Exception catch (error) {
      if (!mounted) return;
      _showMessage('Could not copy budget: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool?> _confirmBudgetRewrite(Map<String, dynamic> preview) {
    final proposedTotal = _number(preview['proposedTotal']);
    final monthlyBudget = _number(preview['monthlyBudget']);
    final exceedsMonthlyBudget = proposedTotal > monthlyBudget;
    final overlaps = preview['overlappingCategories'] is List
        ? (preview['overlappingCategories'] as List)
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList()
        : <Map<String, dynamic>>[];
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace existing budgets?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This month already has budget data. Rewriting replaces '
                'overlapping amounts with those from the selected month.',
              ),
              const SizedBox(height: 12),
              for (final item in overlaps)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    '${item['subcategoryName'] is String ? '${item['categoryName']} / ' : ''}'
                    '${item['subcategoryName'] ?? item['categoryName']}: '
                    '${_rupees(_number(item['currentAmount']))} → '
                    '${_rupees(_number(item['replacementAmount']))}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Monthly total copied: ${_rupees(_number(preview['replacementMonthlyBudget'] ?? preview['monthlyBudget']))}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (preview['currentMonthlyBudget'] is num)
                Text(
                  'Current monthly total: '
                  '${_rupees(_number(preview['currentMonthlyBudget']))}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 8),
              Text(
                'New allocated total: ${_rupees(proposedTotal)} / '
                '${_rupees(monthlyBudget)}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (exceedsMonthlyBudget) ...[
                const SizedBox(height: 8),
                Text(
                  'Rewrite unavailable: copied category budgets exceed the '
                  'source month\'s total budget.',
                  style: TextStyle(color: AppTheme.expenseFor(context)),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: exceedsMonthlyBudget
                ? null
                : () => Navigator.pop(context, true),
            child: const Text('Rewrite budgets'),
          ),
        ],
      ),
    );
  }

  Future<BudgetPeriod?> _showPeriodDialog(List<BudgetPeriod> periods) async {
    final available = periods
        .where(
          (period) =>
              period.month != _period.month || period.year != _period.year,
        )
        .toList();
    if (available.isEmpty) {
      _showMessage('No previous budgets are available to copy.');
      return null;
    }
    var selected = available.first;
    return showDialog<BudgetPeriod>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Copy budget from'),
          content: DropdownButtonFormField<BudgetPeriod>(
            isExpanded: true,
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'Source month'),
            items: available
                .map(
                  (period) => DropdownMenuItem(
                    value: period,
                    child: Text(
                      '${_monthLabel(period.date)} '
                      '(${period.count} budget${period.count == 1 ? '' : 's'})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (period) {
              if (period != null) setDialogState(() => selected = period);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Copy budgets'),
            ),
          ],
        ),
      ),
    );
  }

  Future<_BudgetFormValue?> _showAmountDialog({
    required String title,
    double initialAmount = 0,
    bool mustBePositive = false,
  }) async {
    return showDialog<_BudgetFormValue>(
      context: context,
      builder: (context) => _BudgetAmountDialog(
        title: title,
        initialAmount: initialAmount,
        mustBePositive: mustBePositive,
      ),
    );
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    required String successMessage,
    String failureMessage = 'Could not save budget',
    bool refreshOnFailure = false,
  }) async {
    setState(() => _isSaving = true);
    try {
      await action();
      if (!mounted) return;
      await _loadSnapshot();
      if (!mounted) return;
      _showMessage(successMessage);
    } on Exception catch (error) {
      if (!mounted) return;
      if (refreshOnFailure) await _loadSnapshot();
      if (!mounted) return;
      _showMessage('$failureMessage: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _snapshot == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _snapshot == null) {
      return _BudgetError(message: _error!, onRetry: _loadSnapshot);
    }

    final snapshot = _snapshot;
    return RefreshIndicator(
      onRefresh: _loadSnapshot,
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
                tooltip: 'Back to ${widget.account.name}',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      widget.account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PeriodSelector(
            period: _period,
            onPrevious: () => _changePeriod(-1),
            onNext: () => _changePeriod(1),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _InlineNotice(message: _error!),
          ],
          if (snapshot != null) ...[
            const SizedBox(height: 14),
            _MonthlyBudgetCard(
              snapshot: snapshot,
              onEdit: _isSaving ? null : _editMonthlyBudget,
              onCopy: _isSaving ? null : _copyBudget,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Budgets',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                FilledButton.icon(
                  onPressed: _isSaving ? null : () => _editCategoryBudget(),
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Add budget'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (snapshot.categories.isEmpty)
              const _EmptyBudgets()
            else
              for (final category in snapshot.categories) ...[
                _CategoryBudgetCard(
                  category: category,
                  expanded: _expandedCategories.contains(category.id),
                  onSelect: () => _openCategoryHistory(category),
                  onToggleExpansion: () =>
                      _toggleCategoryExpansion(category.id),
                  onEdit: _isSaving
                      ? null
                      : () => _editCategoryBudget(category),
                  onEditSubcategory: _isSaving
                      ? null
                      : (subcategory) =>
                            _editSubcategoryBudget(category, subcategory),
                  onDelete: _isSaving
                      ? null
                      : () => _deleteCategoryBudget(category),
                  onDeleteSubcategory: _isSaving
                      ? null
                      : (subcategory) => _deleteBudget(
                          subcategory.budgetId,
                          subcategory.name,
                        ),
                ),
                const SizedBox(height: 10),
              ],
            _BudgetTotalCard(snapshot: snapshot),
          ],
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.period,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              _monthLabel(period),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBudgetCard extends StatelessWidget {
  const _MonthlyBudgetCard({
    required this.snapshot,
    required this.onEdit,
    required this.onCopy,
  });

  final BudgetSnapshot snapshot;
  final VoidCallback? onEdit;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = snapshot.monthlyAmount - snapshot.spent;
    final progress = _budgetProgress(snapshot.spent, snapshot.monthlyAmount);
    final progressColor = _budgetProgressColor(
      context,
      snapshot.spent,
      snapshot.monthlyAmount,
    );
    final percent = snapshot.monthlyAmount <= 0
        ? 0
        : (snapshot.spent / snapshot.monthlyAmount * 100).round();
    final usageLabel = snapshot.spent > snapshot.monthlyAmount
        ? 'Over budget'
        : '$percent% spent';
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.track_changes, color: AppTheme.primaryFor(context)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Monthly budget',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              OutlinedButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_all_outlined, size: 15),
                label: const Text('Copy from'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: theme.textTheme.labelSmall,
                ),
              ),
              IconButton(
                tooltip: 'Edit monthly budget',
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _BudgetMetric(
                label: 'Total budget',
                value: _rupees(snapshot.monthlyAmount),
              ),
              _BudgetMetric(
                label: 'Spent',
                value: _rupees(snapshot.spent),
                valueColor: progressColor,
              ),
              _BudgetMetric(
                label: 'Remaining',
                value: _rupees(remaining),
                valueColor: remaining < 0
                    ? AppTheme.expenseFor(context)
                    : AppTheme.incomeFor(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  usageLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  'Allocated ${_rupees(snapshot.allocated)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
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
    this.valueColor,
    this.compact = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(color: valueColor),
        ),
      ],
    );
    if (compact) return content;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _BudgetTotalCard extends StatelessWidget {
  const _BudgetTotalCard({required this.snapshot});

  final BudgetSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = snapshot.monthlyAmount - snapshot.allocated;
    final progress = _budgetProgress(
      snapshot.allocated,
      snapshot.monthlyAmount,
    );
    final color = _budgetProgressColor(
      context,
      snapshot.allocated,
      snapshot.monthlyAmount,
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration(
        context,
        radius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.primaryFor(context).withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.summarize_outlined,
                  color: AppTheme.primaryFor(context),
                  size: 19,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text('Total', style: theme.textTheme.titleSmall)),
              Text(
                _rupees(snapshot.monthlyAmount),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_rupees(snapshot.allocated)} allocated',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Text(
                '${_rupees(remaining)} remaining',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: remaining < 0
                      ? AppTheme.expenseFor(context)
                      : AppTheme.incomeFor(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({
    required this.category,
    required this.expanded,
    required this.onSelect,
    required this.onToggleExpansion,
    required this.onEdit,
    required this.onEditSubcategory,
    required this.onDelete,
    required this.onDeleteSubcategory,
  });

  final BudgetCategory category;
  final bool expanded;
  final VoidCallback onSelect;
  final VoidCallback onToggleExpansion;
  final VoidCallback? onEdit;
  final ValueChanged<BudgetSubcategory>? onEditSubcategory;
  final VoidCallback? onDelete;
  final ValueChanged<BudgetSubcategory>? onDeleteSubcategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryAccent = _categoryColor(context, category.color);
    final budgetAmount = category.categoryBudgetAmount;
    final remaining = budgetAmount - category.spent;
    final hasBudget =
        category.budgetId != null ||
        category.subcategories.any(
          (subcategory) => subcategory.budgetId != null,
        );
    final ratio = _budgetProgress(
      category.spent,
      budgetAmount,
      budgetIsSet: hasBudget,
    );
    final percent = budgetAmount <= 0
        ? 0
        : (category.spent / budgetAmount * 100).round();
    final usageLabel = category.spent > budgetAmount
        ? 'Over budget'
        : '$percent% used';
    final statusColor = _budgetProgressColor(
      context,
      category.spent,
      budgetAmount,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: AppTheme.cardGradientFor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: onSelect,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: expanded
                    ? const EdgeInsets.all(8)
                    : const EdgeInsets.symmetric(vertical: 1),
                decoration: expanded
                    ? BoxDecoration(
                        color: categoryAccent.withValues(
                          alpha: AppTheme.isDark(context) ? 0.14 : 0.07,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: categoryAccent.withValues(alpha: 0.35),
                        ),
                      )
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: categoryAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _categoryIcon(category.icon),
                          size: 19,
                          color: categoryAccent,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (expanded)
                              Text(
                                'CATEGORY BUDGET',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: categoryAccent,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 1),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${_rupees(category.spent)} spent',
                                    style: category.spent > budgetAmount
                                        ? TextStyle(
                                            color: AppTheme.expenseFor(context),
                                          )
                                        : null,
                                  ),
                                  TextSpan(
                                    text: ' · ${_rupees(remaining)} remaining',
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _rupees(budgetAmount),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$percent%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w800,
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
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: theme.colorScheme.outlineVariant,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    usageLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: category.budgetId == null
                      ? 'Add ${category.name} budget'
                      : 'Edit ${category.name} budget',
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  icon: Icon(
                    category.budgetId == null
                        ? Icons.add_circle_outline
                        : Icons.edit_outlined,
                    size: 18,
                  ),
                ),
                if (category.budgetId != null)
                  IconButton(
                    tooltip: 'Delete ${category.name} budget',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                IconButton(
                  tooltip: expanded
                      ? 'Collapse ${category.name}'
                      : 'Expand ${category.name}',
                  onPressed: onToggleExpansion,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  icon: Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                  ),
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryFor(
                    context,
                  ).withValues(alpha: AppTheme.isDark(context) ? 0.07 : 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.subdirectory_arrow_right,
                          size: 17,
                          color: AppTheme.primaryFor(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Subcategories',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppTheme.primaryFor(context),
                          ),
                        ),
                      ],
                    ),
                    if (category.subcategories.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'No subcategories',
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    else
                      for (
                        var index = 0;
                        index < category.subcategories.length;
                        index++
                      ) ...[
                        if (index > 0)
                          Divider(
                            color: theme.colorScheme.outlineVariant,
                            height: 8,
                            thickness: 0.6,
                          ),
                        _SubcategoryBudgetRow(
                          subcategory: category.subcategories[index],
                          onEdit: onEditSubcategory == null
                              ? null
                              : () => onEditSubcategory!(
                                  category.subcategories[index],
                                ),
                          onDelete: onDeleteSubcategory == null
                              ? null
                              : () => onDeleteSubcategory!(
                                  category.subcategories[index],
                                ),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubcategoryBudgetRow extends StatelessWidget {
  const _SubcategoryBudgetRow({
    required this.subcategory,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetSubcategory subcategory;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = subcategory.amount - subcategory.spent;
    final ratio = _budgetProgress(
      subcategory.spent,
      subcategory.amount,
      budgetIsSet: subcategory.budgetId != null,
    );
    final percent = subcategory.amount <= 0
        ? 0
        : (subcategory.spent / subcategory.amount * 100).round();
    final usageLabel = subcategory.spent > subcategory.amount
        ? 'Over budget'
        : '$percent% used';
    final color = _budgetProgressColor(
      context,
      subcategory.spent,
      subcategory.amount,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: _categoryColor(
                    context,
                    subcategory.color,
                  ).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  _categoryIcon(subcategory.icon),
                  size: 17,
                  color: _categoryColor(context, subcategory.color),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subcategory.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                _rupees(subcategory.amount),
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 4,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: color,
            ),
          ),
          const SizedBox(height: 1),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${_rupees(subcategory.spent)} spent',
                        style: subcategory.spent > subcategory.amount
                            ? TextStyle(color: AppTheme.expenseFor(context))
                            : null,
                      ),
                      TextSpan(
                        text:
                            ' · ${_rupees(remaining)} remaining · $usageLabel',
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: subcategory.budgetId == null
                    ? 'Add ${subcategory.name} budget'
                    : 'Edit ${subcategory.name} budget',
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
                icon: Icon(
                  subcategory.budgetId == null
                      ? Icons.add_circle_outline
                      : Icons.edit_outlined,
                  size: 17,
                ),
              ),
              if (subcategory.budgetId != null)
                IconButton(
                  tooltip: 'Delete ${subcategory.name} budget',
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 17),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetHistoryScreen extends StatefulWidget {
  const _CategoryBudgetHistoryScreen({
    required this.account,
    required this.category,
    required this.loadCategoryHistory,
    required this.loadTransactions,
    required this.appLayoutBuilder,
  });

  final DashboardAccount account;
  final BudgetCategory category;
  final Future<List<BudgetCategoryPeriod>> Function({
    required String accountId,
    required String categoryId,
  })?
  loadCategoryHistory;
  final Future<List<AccountTransaction>> Function(
    DashboardAccount account,
    DateTime period,
  )?
  loadTransactions;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<_CategoryBudgetHistoryScreen> createState() =>
      _CategoryBudgetHistoryScreenState();
}

class _CategoryBudgetHistoryScreenState
    extends State<_CategoryBudgetHistoryScreen> {
  List<BudgetCategoryPeriod> _periods = const [];
  String? _error;
  bool _isLoading = true;
  bool _hasUpdates = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final loader =
          widget.loadCategoryHistory ??
          BudgetService.instance.loadCategoryHistory;
      final periods = await loader(
        accountId: widget.account.id,
        categoryId: widget.category.id,
      );
      if (!mounted) return;
      setState(() {
        _periods = periods;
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

  Future<void> _openPeriod(BudgetCategoryPeriod period) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _CategoryMonthTransactionsScreen(
          account: widget.account,
          category: widget.category,
          period: period,
          loadTransactions: widget.loadTransactions,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (updated == true && mounted) {
      _hasUpdates = true;
      await _loadHistory();
    }
  }

  void _goBack() => Navigator.of(context).pop(_hasUpdates);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final page = Scaffold(
      appBar: AppBar(
        leading: CompactBackButton(
          onPressed: _goBack,
          tooltip: 'Back to budgets',
        ),
        title: Text(widget.category.name),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Could not load category budget history: $_error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loadHistory,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                _CategoryDetailHero(category: widget.category),
                const SizedBox(height: 14),
                _CategoryHistorySummaryCard(periods: _periods),
                const SizedBox(height: 20),
                Text('Monthly budgets', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                if (_periods.isEmpty)
                  const _InlineNotice(
                    message: 'No budgets have been set for this category yet.',
                  )
                else
                  for (final period in _periods) ...[
                    _CategoryHistoryMonthCard(
                      period: period,
                      onTap: () => _openPeriod(period),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
    return widget.appLayoutBuilder?.call(page) ?? page;
  }
}

class _CategoryDetailHero extends StatelessWidget {
  const _CategoryDetailHero({required this.category});

  final BudgetCategory category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _categoryColor(context, category.color);
    final budget = category.categoryBudgetAmount;
    final remaining = budget - category.spent;
    final progress = _budgetProgress(
      category.spent,
      budget,
      budgetIsSet: category.budgetId != null,
    );
    final progressColor = _budgetProgressColor(context, category.spent, budget);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(
        context,
        radius: BorderRadius.circular(17),
        highlighted: true,
      ),
      child: Column(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _categoryIcon(category.icon),
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text('Category Budget', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SizedBox(
                width: 92,
                child: _BudgetMetric(
                  label: 'Allocated',
                  value: _rupees(budget),
                  compact: true,
                ),
              ),
              SizedBox(
                width: 92,
                child: _BudgetMetric(
                  label: 'Spent',
                  value: _rupees(category.spent),
                  valueColor: progressColor,
                  compact: true,
                ),
              ),
              SizedBox(
                width: 92,
                child: _BudgetMetric(
                  label: 'Remaining',
                  value: _rupees(remaining),
                  valueColor: remaining < 0
                      ? AppTheme.expenseFor(context)
                      : AppTheme.incomeFor(context),
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: [
              Icon(
                Icons.account_tree_outlined,
                size: 16,
                color: AppTheme.primaryFor(context),
              ),
              const SizedBox(width: 6),
              Text(
                'Subcategories (${category.subcategories.length})',
                style: theme.textTheme.labelLarge,
              ),
              Text(
                '${category.subcategories.where((item) => item.budgetId != null).length} budgeted',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryHistorySummaryCard extends StatelessWidget {
  const _CategoryHistorySummaryCard({required this.periods});

  final List<BudgetCategoryPeriod> periods;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalBudget = periods.fold<double>(
      0,
      (total, period) => total + period.amount,
    );
    final totalSpent = periods.fold<double>(
      0,
      (total, period) => total + period.spent,
    );
    final ratio = _budgetProgress(totalSpent, totalBudget);
    final percent = totalBudget <= 0
        ? 0
        : (totalSpent / totalBudget * 100).round();
    final usageLabel = totalSpent > totalBudget
        ? 'Over budget across budgeted months'
        : '$percent% used across budgeted months';
    final progressColor = _budgetProgressColor(
      context,
      totalSpent,
      totalBudget,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('All-time category summary', style: theme.textTheme.titleMedium),
          const SizedBox(height: 14),
          Row(
            children: [
              _BudgetMetric(label: 'Total budget', value: _rupees(totalBudget)),
              _BudgetMetric(
                label: 'Total spent',
                value: _rupees(totalSpent),
                valueColor: progressColor,
              ),
              _BudgetMetric(label: 'Budget months', value: '${periods.length}'),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: theme.colorScheme.outlineVariant,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            usageLabel,
            style: theme.textTheme.bodySmall?.copyWith(color: progressColor),
          ),
        ],
      ),
    );
  }
}

class _CategoryHistoryMonthCard extends StatelessWidget {
  const _CategoryHistoryMonthCard({required this.period, required this.onTap});

  final BudgetCategoryPeriod period;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = _budgetProgress(period.spent, period.amount);
    final percent = period.amount <= 0
        ? 0
        : (period.spent / period.amount * 100).round();
    final usageLabel = period.spent > period.amount
        ? 'Over budget'
        : '$percent% used';
    final color = _budgetProgressColor(context, period.spent, period.amount);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _monthLabel(period.date),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    _rupees(period.amount),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 5,
                  backgroundColor: theme.colorScheme.outlineVariant,
                  color: color,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_rupees(period.spent)} spent',
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ),
                  Text(
                    usageLabel,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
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

class _CategoryMonthTransactionsScreen extends StatefulWidget {
  const _CategoryMonthTransactionsScreen({
    required this.account,
    required this.category,
    required this.period,
    required this.loadTransactions,
    required this.appLayoutBuilder,
  });

  final DashboardAccount account;
  final BudgetCategory category;
  final BudgetCategoryPeriod period;
  final Future<List<AccountTransaction>> Function(
    DashboardAccount account,
    DateTime period,
  )?
  loadTransactions;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<_CategoryMonthTransactionsScreen> createState() =>
      _CategoryMonthTransactionsScreenState();
}

class _CategoryMonthTransactionsScreenState
    extends State<_CategoryMonthTransactionsScreen> {
  List<AccountTransaction> _transactions = const [];
  String? _error;
  bool _isLoading = true;
  bool _hasUpdates = false;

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
          widget.loadTransactions ?? BudgetService.instance.loadTransactions;
      final transactions = await loader(widget.account, widget.period.date);
      if (!mounted) return;
      setState(() {
        _transactions = transactions
            .where(
              (transaction) =>
                  transaction.categoryId == widget.category.id &&
                  transaction.type == 'expense',
            )
            .toList();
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

  Future<void> _openTransaction(AccountTransaction transaction) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailScreen(
          accountId: widget.account.id,
          transaction: transaction,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (updated == true && mounted) {
      _hasUpdates = true;
      await _loadTransactions();
    }
  }

  void _goBack() => Navigator.of(context).pop(_hasUpdates);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final page = Scaffold(
      appBar: AppBar(
        leading: CompactBackButton(
          onPressed: _goBack,
          tooltip: 'Back to ${widget.category.name} budgets',
        ),
        title: Text(
          '${widget.category.name} · ${_monthLabel(widget.period.date)}',
          style: const TextStyle(fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Could not load transactions: $_error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loadTransactions,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : _transactions.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No transactions found for this category and month.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _transactions.length,
              itemBuilder: (context, index) => TransactionCard(
                transaction: _transactions[index],
                dense: true,
                onTap: () => _openTransaction(_transactions[index]),
              ),
            ),
    );
    return widget.appLayoutBuilder?.call(page) ?? page;
  }
}

class _EmptyBudgets extends StatelessWidget {
  const _EmptyBudgets();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.pie_chart_outline,
            size: 34,
            color: AppTheme.primaryFor(context),
          ),
          const SizedBox(height: 8),
          Text(
            'No expense categories found',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Add expense categories to start planning your budget.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BudgetError extends StatelessWidget {
  const _BudgetError({required this.message, required this.onRetry});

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
              size: 40,
              color: AppTheme.expenseFor(context),
            ),
            const SizedBox(height: 12),
            const Text('Budgets could not be loaded'),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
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

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.expenseFor(context).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.expenseFor(context)),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _BudgetFormValue {
  const _BudgetFormValue({required this.amount});

  final double amount;
}

class _BudgetAmountDialog extends StatefulWidget {
  const _BudgetAmountDialog({
    required this.title,
    required this.initialAmount,
    required this.mustBePositive,
  });

  final String title;
  final double initialAmount;
  final bool mustBePositive;

  @override
  State<_BudgetAmountDialog> createState() => _BudgetAmountDialogState();
}

class _BudgetAmountDialogState extends State<_BudgetAmountDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.initialAmount == 0
          ? ''
          : _amountInputText(widget.initialAmount),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: SizedBox(
        width: double.infinity,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Allocated amount',
                  prefixText: '₹ ',
                ),
                validator: (value) {
                  final amount = double.tryParse(value?.trim() ?? '');
                  if (amount == null ||
                      amount < 0 ||
                      (widget.mustBePositive && amount == 0)) {
                    return 'Enter a valid amount';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.pop(
              context,
              _BudgetFormValue(
                amount: double.parse(_amountController.text.trim()),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _monthLabel(DateTime date) => DateFormat('MMMM yyyy').format(date);

double _number(Object? value) {
  if (value is num) return value.toDouble();
  throw const FormatException(
    'Budget copy preview contained an invalid amount.',
  );
}

String _rupees(double amount) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: amount % 1 == 0 ? 0 : 2,
).format(amount);

String _amountInputText(double amount) =>
    amount % 1 == 0 ? amount.toStringAsFixed(0) : amount.toString();

double _budgetProgress(
  double spent,
  double allocated, {
  bool budgetIsSet = true,
}) {
  if (allocated <= 0) {
    return budgetIsSet && spent > allocated ? 1 : 0;
  }
  return (spent / allocated).clamp(0.0, 1.0);
}

Color _budgetProgressColor(
  BuildContext context,
  double spent,
  double allocated,
) {
  if (spent > allocated) return AppTheme.expenseFor(context);
  if (allocated <= 0) return AppTheme.primaryFor(context);
  final usage = spent / allocated;
  if (usage > 0.9) return AppTheme.expenseFor(context);
  if (usage > 0.75) return AppTheme.warning;
  return AppTheme.primaryFor(context);
}

Color _categoryColor(BuildContext context, String value) {
  final normalized = value.replaceFirst('#', '');
  final parsed = int.tryParse(normalized, radix: 16);
  if (parsed == null) return AppTheme.primaryFor(context);
  return Color(normalized.length == 6 ? 0xFF000000 | parsed : parsed);
}

IconData _categoryIcon(String identifier) => switch (identifier) {
  'food' || 'restaurant' => Icons.restaurant_menu,
  'groceries' => Icons.shopping_cart_outlined,
  'transport' => Icons.directions_car_outlined,
  'home' || 'housing' => Icons.home_outlined,
  'health' => Icons.medical_services_outlined,
  'shopping' => Icons.shopping_bag_outlined,
  'education' => Icons.school_outlined,
  'entertainment' => Icons.movie_outlined,
  'utilities' => Icons.electrical_services_outlined,
  'travel' => Icons.flight_outlined,
  _ => Icons.category_outlined,
};
