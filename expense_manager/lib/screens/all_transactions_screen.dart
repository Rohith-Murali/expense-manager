import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../services/transaction_export_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';
import '../widgets/transaction_card.dart';
import 'transaction_detail_screen.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({
    required this.account,
    this.loadTransactions,
    this.transactionRepository,
    this.onBack,
    this.appLayoutBuilder,
    super.key,
  });

  final DashboardAccount account;
  final Future<List<AccountTransaction>> Function(String accountId)?
  loadTransactions;
  final TransactionDetailRepository? transactionRepository;
  final VoidCallback? onBack;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  final _searchController = TextEditingController();
  List<AccountTransaction>? _transactions;
  String? _error;
  bool _isLoading = true;
  String _sortOrder = 'date-desc';
  String _typeFilter = '';
  String _categoryFilter = '';
  String _subcategoryFilter = '';
  String _paymentTypeFilter = '';
  String _minAmount = '';
  String _maxAmount = '';
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final transactions = widget.loadTransactions != null
          ? await widget.loadTransactions!(widget.account.id)
          : await DashboardService.instance.loadAccountTransactions(
              widget.account.id,
              limit: 1000,
            );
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

  List<AccountTransaction> get _filteredTransactions {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = (_transactions ?? []).where((transaction) {
      if (_typeFilter == 'transfer' &&
          transaction.type != 'transfer-in' &&
          transaction.type != 'transfer-out') {
        return false;
      }
      if (_typeFilter.isNotEmpty &&
          _typeFilter != 'transfer' &&
          transaction.type != _typeFilter) {
        return false;
      }
      if (_categoryFilter.isNotEmpty &&
          transaction.category != _categoryFilter) {
        return false;
      }
      if (_subcategoryFilter.isNotEmpty &&
          transaction.subcategory != _subcategoryFilter) {
        return false;
      }
      if (_paymentTypeFilter.isNotEmpty &&
          transaction.paymentType != _paymentTypeFilter) {
        return false;
      }

      final date = transaction.date;
      if (_dateRange != null &&
          (date == null ||
              date.isBefore(_dateRange!.start) ||
              date.isAfter(
                DateTime(
                  _dateRange!.end.year,
                  _dateRange!.end.month,
                  _dateRange!.end.day,
                  23,
                  59,
                  59,
                  999,
                ),
              ))) {
        return false;
      }

      final amount = transaction.amount.abs();
      final minAmount = double.tryParse(_minAmount);
      final maxAmount = double.tryParse(_maxAmount);
      if (minAmount != null && amount < minAmount) return false;
      if (maxAmount != null && amount > maxAmount) return false;

      if (query.isNotEmpty) {
        final searchable = [
          transaction.description,
          transaction.category,
          transaction.subcategory,
          transaction.paymentType,
          transaction.amount.toString(),
        ];
        if (!searchable.any(
          (value) => (value ?? '').toLowerCase().contains(query),
        )) {
          return false;
        }
      }
      return true;
    }).toList();

    final descending = _sortOrder.endsWith('desc');
    if (_sortOrder.startsWith('amount')) {
      filtered.sort(
        (left, right) =>
            (left.amount.compareTo(right.amount)) * (descending ? -1 : 1),
      );
    } else {
      filtered.sort((left, right) {
        final leftDate = left.date;
        final rightDate = right.date;
        if (leftDate == null || rightDate == null) {
          if (leftDate == rightDate) return 0;
          return leftDate == null ? 1 : -1;
        }
        return leftDate.compareTo(rightDate) * (descending ? -1 : 1);
      });
    }
    return filtered;
  }

  List<MapEntry<DateTime?, List<AccountTransaction>>> _groupTransactions(
    List<AccountTransaction> transactions,
  ) {
    final grouped = <DateTime?, List<AccountTransaction>>{};
    for (final transaction in transactions) {
      final date = transaction.date?.toLocal();
      final day = date == null
          ? null
          : DateTime(date.year, date.month, date.day);
      grouped.putIfAbsent(day, () => []).add(transaction);
    }

    final groups = grouped.entries.toList();
    final dateDescending = _sortOrder != 'date-asc';
    groups.sort((left, right) {
      if (left.key == null || right.key == null) {
        if (left.key == right.key) return 0;
        return left.key == null ? 1 : -1;
      }
      return left.key!.compareTo(right.key!) * (dateDescending ? -1 : 1);
    });

    if (_sortOrder.startsWith('amount')) {
      final amountDescending = _sortOrder.endsWith('desc');
      for (final group in groups) {
        group.value.sort(
          (left, right) =>
              left.amount.compareTo(right.amount) * (amountDescending ? -1 : 1),
        );
      }
    }
    return groups;
  }

  String _dateHeading(DateTime? date) {
    if (date == null) return 'Date unavailable';
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    if (date == todayDate) return 'Today';
    if (date == todayDate.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('EEEE, d MMM yyyy').format(date);
  }

  Widget _monthBubble(BuildContext context, DateTime month) {
    final color = AppTheme.primaryFor(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            border: Border.all(color: color.withValues(alpha: .24)),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            DateFormat('MMMM yyyy').format(month),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  int get _activeFilterCount => [
    _typeFilter,
    _categoryFilter,
    _subcategoryFilter,
    _paymentTypeFilter,
    _minAmount,
    _maxAmount,
    _dateRange,
  ].where((value) => value != null && value != '').length;

  Future<void> _editFilters() async {
    var type = _typeFilter;
    var category = _categoryFilter;
    var subcategory = _subcategoryFilter;
    var paymentType = _paymentTypeFilter;
    var dateRange = _dateRange;
    var validationError = '';
    final minController = TextEditingController(text: _minAmount);
    final maxController = TextEditingController(text: _maxAmount);
    final transactions = _transactions ?? const <AccountTransaction>[];
    final categories =
        transactions
            .map((transaction) => transaction.category)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    final subcategories =
        transactions
            .map((transaction) => transaction.subcategory)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    final paymentTypes =
        transactions
            .map((transaction) => transaction.paymentType)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.viewInsetsOf(context).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filter transactions',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close filters',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _FilterDropdown(
                    label: 'Type',
                    value: type,
                    options: const [
                      ('', 'All types'),
                      ('expense', 'Expense'),
                      ('income', 'Income'),
                      ('transfer', 'Transfers'),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => type = value ?? ''),
                  ),
                  const SizedBox(height: 12),
                  _FilterDropdown(
                    label: 'Category',
                    value: category,
                    options: [
                      ('', 'All categories'),
                      ...categories.map((value) => (value, value)),
                    ],
                    onChanged: (value) => setSheetState(() {
                      category = value ?? '';
                      if (category.isEmpty) subcategory = '';
                    }),
                  ),
                  const SizedBox(height: 12),
                  _FilterDropdown(
                    label: 'Subcategory',
                    value: subcategory,
                    options: [
                      ('', 'All subcategories'),
                      ...subcategories.map((value) => (value, value)),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => subcategory = value ?? ''),
                  ),
                  const SizedBox(height: 12),
                  _FilterDropdown(
                    label: 'Payment type',
                    value: paymentType,
                    options: [
                      ('', 'All payment types'),
                      ...paymentTypes.map((value) => (value, value)),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => paymentType = value ?? ''),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final selected = await showDateRangePicker(
                        context: sheetContext,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                        initialDateRange: dateRange,
                      );
                      if (selected != null) {
                        setSheetState(() => dateRange = selected);
                      }
                    },
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(
                      dateRange == null
                          ? 'Any date'
                          : '${DateFormat('d MMM yyyy').format(dateRange!.start)} – ${DateFormat('d MMM yyyy').format(dateRange!.end)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (dateRange != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setSheetState(() => dateRange = null),
                        child: const Text('Clear date range'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Minimum amount',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: maxController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Maximum amount',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (validationError.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      validationError,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            setSheetState(() {
                              type = '';
                              category = '';
                              subcategory = '';
                              paymentType = '';
                              dateRange = null;
                              minController.clear();
                              maxController.clear();
                              validationError = '';
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final min = minController.text.trim();
                            final max = maxController.text.trim();
                            final parsedMin = min.isEmpty
                                ? null
                                : double.tryParse(min);
                            final parsedMax = max.isEmpty
                                ? null
                                : double.tryParse(max);
                            if ((min.isNotEmpty && parsedMin == null) ||
                                (max.isNotEmpty && parsedMax == null)) {
                              setSheetState(
                                () => validationError = 'Enter a valid amount.',
                              );
                              return;
                            }
                            if (parsedMin != null &&
                                parsedMax != null &&
                                parsedMin > parsedMax) {
                              setSheetState(
                                () => validationError =
                                    'Minimum amount must not exceed maximum.',
                              );
                              return;
                            }
                            setState(() {
                              _typeFilter = type;
                              _categoryFilter = category;
                              _subcategoryFilter = subcategory;
                              _paymentTypeFilter = paymentType;
                              _dateRange = dateRange;
                              _minAmount = min;
                              _maxAmount = max;
                            });
                            Navigator.pop(sheetContext);
                          },
                          child: const Text('Apply filters'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    minController.dispose();
    maxController.dispose();
  }

  void _clearFilters() {
    setState(() {
      _typeFilter = '';
      _categoryFilter = '';
      _subcategoryFilter = '';
      _paymentTypeFilter = '';
      _minAmount = '';
      _maxAmount = '';
      _dateRange = null;
      _searchController.clear();
    });
  }

  Future<void> _openTransaction(AccountTransaction transaction) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailScreen(
          accountId: widget.account.id,
          transaction: transaction,
          repository: widget.transactionRepository,
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
    if (updated == true && mounted) await _loadTransactions();
  }

  Future<void> _openExportPreview() async {
    final transactions = _filteredTransactions;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => _ExportPreviewSheet(
        accountName: widget.account.name,
        transactions: transactions,
        onExport: (format) async {
          Navigator.pop(sheetContext);
          try {
            final service = TransactionExportService.instance;
            final result = format == _ExportFormat.pdf
                ? await service.writePdf(
                    accountName: widget.account.name,
                    transactions: transactions,
                  )
                : await service.writeCsv(
                    accountName: widget.account.name,
                    transactions: transactions,
                  );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    result.path == null
                        ? 'Export downloaded.'
                        : 'Export saved to ${result.path}',
                  ),
                ),
              );
            }
          } on Exception catch (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Could not export transactions: $error'),
                ),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBack = widget.onBack;
    final transactions = _filteredTransactions;
    final groups = _groupTransactions(transactions);
    final transactionRows = <Widget>[];
    var rowIndex = 0;
    DateTime? previousMonth;

    for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      final group = groups[groupIndex];
      final date = group.key;
      final month = date == null ? null : DateTime(date.year, date.month);
      final isNewMonth =
          month != null &&
          (previousMonth == null ||
              month.year != previousMonth.year ||
              month.month != previousMonth.month);
      if (month != null && isNewMonth) {
        transactionRows.add(
          Padding(
            padding: EdgeInsets.fromLTRB(16, groupIndex == 0 ? 8 : 14, 16, 2),
            child: _monthBubble(context, month),
          ),
        );
        previousMonth = month;
      }
      transactionRows.add(
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            isNewMonth
                ? 3
                : groupIndex == 0
                ? 8
                : 14,
            16,
            5,
          ),
          child: Text(
            _dateHeading(group.key),
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppTheme.primaryFor(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      for (final transaction in group.value) {
        transactionRows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TransactionCard(
              transaction: transaction,
              dense: true,
              onTap: () => _openTransaction(transaction),
            ),
          ),
        );
        rowIndex++;
        if (rowIndex < transactions.length) {
          transactionRows.add(
            Divider(height: 1, thickness: .7, color: theme.dividerColor),
          );
        }
      }
    }

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
            child: Row(
              children: [
                if (onBack != null)
                  CompactBackButton(
                    tooltip: 'Back to account',
                    onPressed: onBack,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All Transactions',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Export filtered transactions',
                  onPressed: _transactions == null ? null : _openExportPreview,
                  icon: const Icon(Icons.file_download_outlined),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.account.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.primaryFor(context),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search transactions',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sortOrder,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sort by',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'date-desc',
                            child: Text(
                              'Newest first',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'date-asc',
                            child: Text(
                              'Oldest first',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'amount-desc',
                            child: Text(
                              'Highest amount',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'amount-asc',
                            child: Text(
                              'Lowest amount',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _sortOrder = value ?? 'date-desc'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _editFilters,
                      icon: const Icon(Icons.filter_list, size: 18),
                      label: Text(
                        _activeFilterCount == 0
                            ? 'Filters'
                            : 'Filters ($_activeFilterCount)',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                    ),
                  ],
                ),
                if (_activeFilterCount > 0 || _searchController.text.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear all'),
                    ),
                  ),
                Text(
                  '${transactions.length} transactions found',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading && _transactions == null
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _transactions == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadTransactions,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : transactions.isEmpty
                ? Center(
                    child: Text(
                      'No transactions found.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadTransactions,
                    color: AppTheme.primaryFor(context),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 24),
                      children: transactionRows,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

enum _ExportFormat { pdf, csv }

class _ExportPreviewSheet extends StatelessWidget {
  const _ExportPreviewSheet({
    required this.accountName,
    required this.transactions,
    required this.onExport,
  });

  final String accountName;
  final List<AccountTransaction> transactions;
  final Future<void> Function(_ExportFormat format) onExport;

  String _typeLabel(String type) => switch (type) {
    'income' => 'Income',
    'expense' => 'Expense',
    'transfer-in' => 'Transfer in',
    'transfer-out' => 'Transfer out',
    _ => type,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final money = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Export preview', style: theme.textTheme.titleLarge),
              const SizedBox(height: 3),
              Text(
                '$accountName · ${transactions.length} filtered transaction${transactions.length == 1 ? '' : 's'}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: transactions.isEmpty
                    ? Center(
                        child: Text(
                          'No filtered transactions to export.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        itemCount: transactions.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final transaction = transactions[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 76,
                                  child: Text(
                                    transaction.date == null
                                        ? '—'
                                        : DateFormat(
                                            'd MMM yy',
                                          ).format(transaction.date!.toLocal()),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        transaction.description.isEmpty
                                            ? 'Untitled transaction'
                                            : transaction.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        [
                                          _typeLabel(transaction.type),
                                          if (transaction.category != null)
                                            transaction.category!,
                                        ].join(' · '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  money.format(transaction.amount),
                                  style: theme.textTheme.labelLarge,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: transactions.isEmpty
                          ? null
                          : () => onExport(_ExportFormat.csv),
                      icon: const Icon(Icons.table_view_outlined),
                      label: const Text('Export CSV'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: transactions.isEmpty
                          ? null
                          : () => onExport(_ExportFormat.pdf),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Export PDF'),
                    ),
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

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options
          .map(
            (option) => DropdownMenuItem(
              value: option.$1,
              child: Text(option.$2, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
