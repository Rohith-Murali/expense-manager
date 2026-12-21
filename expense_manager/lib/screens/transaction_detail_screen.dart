import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    required this.accountId,
    required this.transaction,
    this.repository,
    super.key,
  });

  final String accountId;
  final AccountTransaction transaction;
  final TransactionDetailRepository? repository;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  Map<String, dynamic> _details = {};
  Map<String, dynamic>? _category;
  Map<String, dynamic>? _subcategory;
  Map<String, dynamic>? _paymentType;
  Map<String, dynamic>? _creditCard;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _subcategories = [];
  List<Map<String, dynamic>> _paymentTypes = [];
  List<Map<String, dynamic>> _accounts = [];
  DateTime _date = DateTime.now();
  double _amount = 0;
  String _type = 'expense';
  String? _saveTransactionId;
  String? _formAccountId;
  String? _loadError;
  String? _lookupError;
  String? _actionError;
  bool _isLoading = true;
  bool _hasLoadedDetails = false;
  bool _isEditing = false;
  bool _isLoadingLookups = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  TransactionDetailRepository get _repository =>
      widget.repository ?? TransactionDetailService.instance;

  bool get _isTransfer => _type == 'transfer-in' || _type == 'transfer-out';
  bool get _isSharedExpense => _details['repaymentId'] != null;

  @override
  void initState() {
    super.initState();
    _date = widget.transaction.date ?? DateTime.now();
    _amount = widget.transaction.amount.abs();
    _type = widget.transaction.type;
    _descriptionController.text = widget.transaction.description;
    _saveTransactionId = widget.transaction.id;
    _formAccountId = widget.accountId;
    _category = _fallbackEntity(
      name: widget.transaction.category,
      icon: widget.transaction.categoryIcon,
    );
    _subcategory = _fallbackEntity(name: widget.transaction.subcategory);
    _paymentType = _fallbackEntity(
      name: widget.transaction.paymentType,
      icon: widget.transaction.paymentTypeIcon,
    );
    _loadTransaction();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadTransaction() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final response = await _repository.loadTransaction(
        widget.accountId,
        widget.transaction.id,
      );
      final original = Map<String, dynamic>.from(response);
      var details = original;
      var saveTransactionId = widget.transaction.id;

      final linked = _asMap(original['linkedTransaction']);
      if (original['isCreditCardPurchaseMirror'] == true && linked != null) {
        details = linked;
      } else if (original['type'] == 'transfer-in' && linked != null) {
        details = {
          ...linked,
          'type': 'transfer-out',
          'toAccountId': original['accountId'],
        };
        saveTransactionId = _entityId(linked['_id']) ?? widget.transaction.id;
      } else if (original['type'] == 'transfer-out' &&
          _entityId(original['toAccountId']) == null &&
          linked != null) {
        details = {...original, 'toAccountId': linked['accountId']};
      }

      if (!mounted) return;
      setState(() {
        _details = details;
        _saveTransactionId = saveTransactionId;
        _type = details['type'] is String
            ? details['type'] as String
            : widget.transaction.type;
        _amount = _number(details['amount'], widget.transaction.amount).abs();
        _date =
            _parseDate(details['date']) ??
            widget.transaction.date ??
            DateTime.now();
        _descriptionController.text = details['description'] is String
            ? details['description'] as String
            : widget.transaction.description;
        _notesController.text = details['notes'] is String
            ? details['notes'] as String
            : '';
        _category = _entityWithFallback(
          details['categoryId'],
          name: widget.transaction.category,
          icon: widget.transaction.categoryIcon,
        );
        _subcategory = _entityWithFallback(
          details['subcategoryId'],
          name: widget.transaction.subcategory,
        );
        _paymentType = _entityWithFallback(
          details['paymentTypeId'],
          name: widget.transaction.paymentType,
          icon: widget.transaction.paymentTypeIcon,
        );
        _creditCard = _asMap(details['creditCardAccountId']);
        _formAccountId = _entityId(details['accountId']) ?? widget.accountId;
        _hasLoadedDetails = true;
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadLookups() async {
    if (_isTransfer) return;
    final accountId = _formAccountId;
    if (accountId == null) {
      setState(
        () => _lookupError = 'Could not identify the transaction account.',
      );
      return;
    }

    setState(() {
      _isLoadingLookups = true;
      _lookupError = null;
    });
    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _repository.loadCategories(accountId, _type),
        _repository.loadPaymentTypes(accountId, _type),
        _repository.loadAccounts(),
      ]);
      final categories = results[0];
      final paymentTypes = results[1];
      final accounts = results[2];
      final categoryId = _entityId(_category?['_id']);
      final subcategories = categoryId == null
          ? <Map<String, dynamic>>[]
          : await _repository.loadSubcategories(accountId, categoryId);

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _paymentTypes = paymentTypes;
        _accounts = accounts;
        _subcategories = subcategories;
        _category = _matchOption(categories, _category);
        _subcategory = _matchOption(subcategories, _subcategory);
        _paymentType = _matchOption(paymentTypes, _paymentType);
        _creditCard = _matchAccount(accounts, _creditCard);
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _lookupError = error.toString());
    } finally {
      if (mounted) setState(() => _isLoadingLookups = false);
    }
  }

  Future<void> _beginEditing() async {
    if (!_hasLoadedDetails || _isSharedExpense) return;
    setState(() {
      _isEditing = true;
      _actionError = null;
    });
    await _loadLookups();
  }

  Future<Map<String, dynamic>?> _chooseOption({
    required String title,
    required List<Map<String, dynamic>> options,
    String? selectedId,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: options.isEmpty
                    ? Center(
                        child: Text(
                          'No options available.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        itemCount: options.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: Theme.of(context).dividerColor,
                        ),
                        itemBuilder: (context, index) {
                          final option = options[index];
                          final id = option['_selectionId'] is String
                              ? option['_selectionId'] as String
                              : _entityId(option['_id']);
                          final selected = id != null && id == selectedId;
                          return ListTile(
                            leading: _OptionIcon(option: option),
                            title: Text(
                              option['name'] is String
                                  ? option['name'] as String
                                  : 'Unnamed',
                            ),
                            trailing: selected
                                ? Icon(
                                    Icons.check_circle,
                                    color: AppTheme.primaryFor(context),
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, option),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectCategory() async {
    final option = await _chooseOption(
      title: 'Select category',
      options: _categories,
      selectedId: _entityId(_category?['_id']),
    );
    if (option == null || !mounted) return;
    setState(() {
      _category = option;
      _subcategory = null;
      _subcategories = [];
      _lookupError = null;
    });

    final categoryId = _entityId(option['_id']);
    if (categoryId == null || _formAccountId == null) return;
    try {
      final subcategories = await _repository.loadSubcategories(
        _formAccountId!,
        categoryId,
      );
      if (mounted) setState(() => _subcategories = subcategories);
    } on Exception catch (error) {
      if (mounted) setState(() => _lookupError = error.toString());
    }
  }

  Future<void> _selectSubcategory() async {
    if (_category == null) return;
    final option = await _chooseOption(
      title: 'Select subcategory',
      options: _subcategories,
      selectedId: _entityId(_subcategory?['_id']),
    );
    if (option != null && mounted) {
      setState(() => _subcategory = option);
    }
  }

  Future<void> _selectPaymentType() async {
    final options = <Map<String, dynamic>>[
      ..._paymentTypes.map(
        (paymentType) => {
          ...paymentType,
          '_selectionId': 'payment:${_entityId(paymentType['_id'])}',
          '_optionKind': 'payment',
        },
      ),
      ..._accounts
          .where((account) => account['type'] == 'CREDIT_CARD')
          .map(
            (account) => {
              ...account,
              '_selectionId': 'card:${_entityId(account['_id'])}',
              '_optionKind': 'card',
              'icon': account['icon'] ?? 'card',
            },
          ),
    ];
    final selectedId = _creditCard != null
        ? 'card:${_entityId(_creditCard?['_id'])}'
        : 'payment:${_entityId(_paymentType?['_id'])}';
    final option = await _chooseOption(
      title: 'Select payment type',
      options: options,
      selectedId: selectedId,
    );
    if (option == null || !mounted) return;
    setState(() {
      if (option['_optionKind'] == 'card') {
        _creditCard = option;
        _paymentType = null;
      } else {
        _paymentType = option;
        _creditCard = null;
      }
    });
  }

  Future<void> _selectDateTime() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (selectedDate == null || !mounted) return;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (selectedTime == null || !mounted) return;
    setState(() {
      _date = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  Future<void> _showCalculator() async {
    final result = await showDialog<double>(
      context: context,
      builder: (context) => _AmountCalculatorDialog(initialValue: _amount),
    );
    if (result != null && mounted) setState(() => _amount = result);
  }

  Future<void> _save() async {
    if (_amount <= 0 || !_amount.isFinite) {
      setState(() => _actionError = 'Enter an amount greater than zero.');
      return;
    }
    if (!_isTransfer &&
        (_entityId(_category?['_id']) == null ||
            (_entityId(_paymentType?['_id']) == null && _creditCard == null))) {
      setState(
        () =>
            _actionError = 'Choose a category and payment type before saving.',
      );
      return;
    }
    if (_isTransfer && _entityId(_details['toAccountId']) == null) {
      setState(() => _actionError = 'The destination account is unavailable.');
      return;
    }

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      final payload = <String, dynamic>{
        'type': _isTransfer ? 'transfer' : _type,
        'amount': _amount,
        'date': _date.toUtc().toIso8601String(),
        'description': _descriptionController.text.trim(),
        'notes': _notesController.text.trim(),
      };
      if (_isTransfer) {
        payload['toAccountId'] = _entityId(_details['toAccountId']);
      } else {
        payload['categoryId'] = _entityId(_category?['_id']);
        payload['subcategoryId'] = _entityId(_subcategory?['_id']);
        payload['paymentTypeId'] = _entityId(_paymentType?['_id']);
        payload['creditCardAccountId'] = _entityId(_creditCard?['_id']);
      }

      await _repository.updateTransaction(
        widget.accountId,
        _saveTransactionId ?? widget.transaction.id,
        payload,
      );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text(
          'This transaction will be permanently removed from this account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _actionError = null;
    });
    try {
      await _repository.deleteTransaction(
        widget.accountId,
        _saveTransactionId ?? widget.transaction.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transactionColor = _type == 'income' || _type == 'transfer-in'
        ? AppTheme.incomeFor(context)
        : _isTransfer
        ? AppTheme.transferFor(context)
        : AppTheme.expenseFor(context);
    final categoryName = _entityName(_category) ?? '—';
    final subcategoryName = _entityName(_subcategory) ?? '—';
    final paymentName =
        _entityName(_creditCard) ??
        _entityName(_paymentType) ??
        widget.transaction.paymentType ??
        (_isTransfer ? 'Bank transfer' : '—');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction details'),
        actions: [
          if (_hasLoadedDetails && !_isEditing && !_isSharedExpense)
            IconButton(
              tooltip: 'Edit transaction',
              onPressed: _beginEditing,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (_hasLoadedDetails && !_isEditing)
            IconButton(
              tooltip: 'Delete transaction',
              onPressed: _isDeleting ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadError != null)
                    _MessageCard(
                      message:
                          'Could not load complete transaction details. $_loadError',
                      action: 'Retry',
                      onPressed: _loadTransaction,
                    ),
                  if (_lookupError != null)
                    _MessageCard(
                      message: 'Could not load form options. $_lookupError',
                      action: 'Retry',
                      onPressed: _loadLookups,
                    ),
                  if (_actionError != null)
                    _MessageCard(message: _actionError!),
                  _TransactionHero(
                    type: _type,
                    amount: _amount,
                    color: transactionColor,
                    category: categoryName,
                    icon: _isTransfer ? 'transfer' : _category?['icon'],
                  ),
                  const SizedBox(height: 14),
                  if (_isSharedExpense)
                    const _MessageCard(
                      message: 'This shared expense must be edited through its repayment.',
                    ),
                  if (_isEditing) ...[
                    _buildForm(
                      context,
                      categoryName,
                      subcategoryName,
                      paymentName,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => setState(() {
                                    _isEditing = false;
                                    _actionError = null;
                                  }),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : _save,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Save changes',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    _buildDetails(
                      context,
                      categoryName,
                      subcategoryName,
                      paymentName,
                    ),
                    const SizedBox(height: 18),
                    if (_hasLoadedDetails && !_isSharedExpense)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isDeleting ? null : _confirmDelete,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Delete'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.colorScheme.error,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _beginEditing,
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit transaction'),
                            ),
                          ),
                        ],
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildDetails(
    BuildContext context,
    String categoryName,
    String subcategoryName,
    String paymentName,
  ) {
    final account = _asMap(_details['accountId']);
    final destination = _asMap(_details['toAccountId']);
    final balance = _number(
      _details['balanceAfter'],
      widget.transaction.balanceAfter,
    );
    return Container(
      decoration: _cardDecoration(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _DetailRow(
            label: 'Date and time',
            value: _dateFormat.format(_date),
            icon: Icons.schedule_outlined,
          ),
          _DetailRow(
            label: 'Amount',
            value: _currencyFormat.format(_amount),
            icon: Icons.payments_outlined,
          ),
          if (!_isTransfer) ...[
            _DetailRow(
              label: 'Category',
              value: categoryName,
              icon: _categoryIcon(_category?['icon']),
            ),
            _DetailRow(
              label: 'Subcategory',
              value: subcategoryName,
              icon: Icons.subdirectory_arrow_right,
            ),
            _DetailRow(
              label: 'Payment type',
              value: paymentName,
              icon: _paymentIcon(
                _creditCard?['icon'] ?? _paymentType?['icon'],
                paymentName,
              ),
            ),
          ] else ...[
            _DetailRow(
              label: 'From account',
              value: _entityName(account) ?? widget.accountId,
              icon: Icons.account_balance_wallet_outlined,
            ),
            _DetailRow(
              label: 'To account',
              value: _entityName(destination) ?? '—',
              icon: Icons.account_balance_outlined,
            ),
          ],
          _DetailRow(
            label: 'Balance after transaction',
            value: _currencyFormat.format(balance),
            icon: Icons.account_balance_outlined,
          ),
          _DetailRow(
            label: 'Description',
            value: _descriptionController.text.trim().isEmpty
                ? 'No description'
                : _descriptionController.text.trim(),
            icon: Icons.notes_outlined,
          ),
          if (_notesController.text.trim().isNotEmpty)
            _DetailRow(
              label: 'Notes',
              value: _notesController.text.trim(),
              icon: Icons.sticky_note_2_outlined,
            ),
        ],
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    String categoryName,
    String subcategoryName,
    String paymentName,
  ) {
    return Container(
      decoration: _cardDecoration(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditField(
            label: 'Amount',
            value: _currencyFormat.format(_amount),
            icon: Icons.calculate_outlined,
            onPressed: _showCalculator,
          ),
          const SizedBox(height: 14),
          _EditField(
            label: 'Date and time',
            value: _dateFormat.format(_date),
            icon: Icons.calendar_month_outlined,
            onPressed: _selectDateTime,
          ),
          if (!_isTransfer) ...[
            const SizedBox(height: 14),
            _EditField(
              label: 'Category',
              value: categoryName,
              icon: _categoryIcon(_category?['icon']),
              onPressed: _isLoadingLookups ? null : _selectCategory,
            ),
            const SizedBox(height: 14),
            _EditField(
              label: 'Subcategory',
              value: subcategoryName,
              icon: Icons.subdirectory_arrow_right,
              onPressed: _category == null || _isLoadingLookups
                  ? null
                  : _selectSubcategory,
            ),
            const SizedBox(height: 14),
            _EditField(
              label: 'Payment type',
              value: paymentName,
              icon: _paymentIcon(
                _creditCard?['icon'] ?? _paymentType?['icon'],
                paymentName,
              ),
              onPressed: _isLoadingLookups ? null : _selectPaymentType,
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _descriptionController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Description',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notesController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Notes',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.sticky_note_2_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionHero extends StatelessWidget {
  const _TransactionHero({
    required this.type,
    required this.amount,
    required this.color,
    required this.category,
    required this.icon,
  });

  final String type;
  final double amount;
  final Color color;
  final String category;
  final Object? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(_categoryIcon(icon), color: color, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _typeLabel(type),
                  style: TextStyle(
                    color: _secondaryColor(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${type == 'income' || type == 'transfer-in'
                    ? '+'
                    : type.startsWith('transfer')
                    ? ''
                    : '-'}${_currencyFormat.format(amount)}',
                style: TextStyle(
                  color: color,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppTheme.primaryFor(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _mutedColor(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: _textColor(context),
                    fontWeight: FontWeight.w600,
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

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppTheme.primaryFor(context)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _textColor(context)),
                ),
              ),
              Icon(
                Icons.expand_more,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionIcon extends StatelessWidget {
  const _OptionIcon({required this.option});

  final Map<String, dynamic> option;

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(option['color']) ?? AppTheme.primaryFor(context);
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(_categoryIcon(option['icon']), color: color, size: 20),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, this.action, this.onPressed});

  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(
              color: action == null
                  ? _secondaryColor(context)
                  : Theme.of(context).colorScheme.error,
            ),
          ),
          if (action != null && onPressed != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onPressed, child: Text(action!)),
            ),
        ],
      ),
    );
  }
}

class _AmountCalculatorDialog extends StatefulWidget {
  const _AmountCalculatorDialog({required this.initialValue});

  final double initialValue;

  @override
  State<_AmountCalculatorDialog> createState() =>
      _AmountCalculatorDialogState();
}

class _AmountCalculatorDialogState extends State<_AmountCalculatorDialog> {
  late final TextEditingController _controller;
  String? _error;

  static const _buttons = [
    'C',
    '⌫',
    '(',
    ')',
    '7',
    '8',
    '9',
    '÷',
    '4',
    '5',
    '6',
    '×',
    '1',
    '2',
    '3',
    '−',
    '0',
    '.',
    '=',
    '+',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _append(String value) {
    var expression = _controller.text;
    if (value == 'C') {
      expression = '0';
    } else if (value == '⌫') {
      expression = expression.length <= 1
          ? '0'
          : expression.substring(0, expression.length - 1);
    } else if (value == '=') {
      final result = _evaluateExpression(expression);
      if (result == null) {
        setState(() => _error = 'Enter a valid calculation.');
        return;
      }
      expression = _formatCalculation(result);
    } else {
      final operator = switch (value) {
        '÷' => '/',
        '×' => '*',
        '−' => '-',
        _ => value,
      };
      if (RegExp(r'^\d$').hasMatch(operator)) {
        expression = expression == '0' ? operator : '$expression$operator';
      } else if (operator == '.') {
        final currentNumber = expression.split(RegExp(r'[+\-*/()]')).last;
        if (!currentNumber.contains('.')) {
          expression = currentNumber.isEmpty
              ? '${expression}0.'
              : '$expression.';
        }
      } else if (operator == '(') {
        expression = expression == '0'
            ? '('
            : '$expression${RegExp(r'[\d)]$').hasMatch(expression) ? '*' : ''}(';
      } else if (operator == ')') {
        expression = '$expression)';
      } else if (RegExp(r'[+\-*/]$').hasMatch(expression)) {
        expression =
            '${expression.substring(0, expression.length - 1)}$operator';
      } else {
        expression = '$expression$operator';
      }
    }
    setState(() {
      _controller.text = expression;
      _controller.selection = TextSelection.collapsed(
        offset: expression.length,
      );
      _error = null;
    });
  }

  void _apply() {
    final result = _evaluateExpression(_controller.text);
    if (result == null || result <= 0) {
      setState(() => _error = 'Enter a valid amount greater than zero.');
      return;
    }
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Calculate amount'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              textAlign: TextAlign.right,
              style: theme.textTheme.headlineSmall,
              decoration: const InputDecoration(
                labelText: 'Calculation',
                prefixText: '₹ ',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
              childAspectRatio: 1.45,
              children: [
                for (final button in _buttons)
                  OutlinedButton(
                    onPressed: () => _append(button),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor:
                          const {'÷', '×', '−', '+'}.contains(button)
                          ? AppTheme.primaryFor(context)
                          : _textColor(context),
                    ),
                    child: Text(
                      button,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _apply, child: const Text('Apply')),
      ],
    );
  }
}

class _ExpressionParser {
  _ExpressionParser(this.input);

  final String input;
  var _position = 0;

  double? parse() {
    try {
      final result = _expression();
      if (_position != input.length || !result.isFinite) return null;
      return result;
    } on FormatException {
      return null;
    }
  }

  double _expression() {
    var value = _term();
    while (_peek == '+' || _peek == '-') {
      final operator = input[_position++];
      final right = _term();
      value = operator == '+' ? value + right : value - right;
    }
    return value;
  }

  double _term() {
    var value = _factor();
    while (_peek == '*' || _peek == '/') {
      final operator = input[_position++];
      final right = _factor();
      value = operator == '*' ? value * right : value / right;
    }
    return value;
  }

  double _factor() {
    if (_peek == '+' || _peek == '-') {
      final operator = input[_position++];
      final value = _factor();
      return operator == '-' ? -value : value;
    }
    if (_peek == '(') {
      _position++;
      final value = _expression();
      if (_peek != ')') throw const FormatException();
      _position++;
      return value;
    }

    final start = _position;
    var decimalCount = 0;
    while (_position < input.length) {
      final character = input[_position];
      if (character == '.') {
        decimalCount++;
        if (decimalCount > 1) throw const FormatException();
      } else if (character.codeUnitAt(0) < 48 || character.codeUnitAt(0) > 57) {
        break;
      }
      _position++;
    }
    if (start == _position) throw const FormatException();
    final value = double.tryParse(input.substring(start, _position));
    if (value == null) throw const FormatException();
    return value;
  }

  String? get _peek => _position < input.length ? input[_position] : null;
}

double? _evaluateExpression(String expression) =>
    _ExpressionParser(expression.replaceAll(' ', '')).parse();

String _formatCalculation(double amount) =>
    double.parse(amount.toStringAsFixed(2)).toString();

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

String? _entityId(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  final map = _asMap(value);
  final id = map?['_id'];
  return id is String && id.isNotEmpty ? id : null;
}

String? _entityName(Map<String, dynamic>? value) {
  final name = value?['name'];
  return name is String && name.isNotEmpty ? name : null;
}

Map<String, dynamic>? _fallbackEntity({String? name, String? icon}) {
  if (name == null || name.isEmpty) return null;
  final entity = <String, dynamic>{'name': name};
  if (icon != null) entity['icon'] = icon;
  return entity;
}

Map<String, dynamic>? _entityWithFallback(
  Object? value, {
  String? name,
  String? icon,
}) {
  final entity = _asMap(value);
  if (entity != null) {
    final normalized = <String, dynamic>{};
    if (name != null) normalized['name'] = name;
    if (icon != null) normalized['icon'] = icon;
    normalized.addAll(entity);
    return normalized;
  }
  final id = _entityId(value);
  if (id != null) {
    final normalized = <String, dynamic>{'_id': id};
    if (name != null) normalized['name'] = name;
    if (icon != null) normalized['icon'] = icon;
    return normalized;
  }
  return _fallbackEntity(name: name, icon: icon);
}

Map<String, dynamic>? _matchOption(
  List<Map<String, dynamic>> options,
  Map<String, dynamic>? selected,
) {
  if (selected == null) return null;
  final id = _entityId(selected['_id']);
  if (id == null) return selected;
  for (final option in options) {
    if (_entityId(option['_id']) == id) return option;
  }
  return selected;
}

Map<String, dynamic>? _matchAccount(
  List<Map<String, dynamic>> accounts,
  Map<String, dynamic>? selected,
) {
  if (selected == null) return null;
  final id = _entityId(selected['_id']);
  if (id == null) return selected;
  for (final account in accounts) {
    if (_entityId(account['_id']) == id) return account;
  }
  return selected;
}

DateTime? _parseDate(Object? value) {
  if (value is DateTime) return value.toLocal();
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

double _number(Object? value, double fallback) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

String _typeLabel(String type) => switch (type) {
  'transfer-in' || 'transfer-out' => 'Transfer',
  'income' => 'Income',
  'expense' => 'Expense',
  _ => type.isEmpty ? 'Transaction' : type,
};

IconData _categoryIcon(Object? identifier) => switch (identifier) {
  'food' => Icons.restaurant_menu,
  'groceries' => Icons.shopping_cart_outlined,
  'transport' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'health' => Icons.health_and_safety_outlined,
  'salary' || 'business' => Icons.payments_outlined,
  'gift' => Icons.card_giftcard_outlined,
  'travel' => Icons.flight_outlined,
  'education' => Icons.school_outlined,
  'bills' => Icons.receipt_long_outlined,
  'internet' => Icons.wifi_outlined,
  'bank' => Icons.account_balance_outlined,
  'card' || 'wallet' => Icons.credit_card_outlined,
  'cash' => Icons.payments_outlined,
  'transfer' => Icons.swap_horiz,
  _ => Icons.category_outlined,
};

IconData _paymentIcon(Object? identifier, String label) {
  switch (identifier) {
    case 'mobile':
      return Icons.smartphone_outlined;
    case 'cash':
      return Icons.payments_outlined;
    case 'card':
      return Icons.credit_card_outlined;
    case 'bank':
      return Icons.account_balance_outlined;
  }
  final normalized = label.toLowerCase();
  if (normalized.contains('upi')) return Icons.smartphone_outlined;
  if (normalized.contains('cash')) return Icons.payments_outlined;
  if (normalized.contains('card')) return Icons.credit_card_outlined;
  if (normalized.contains('bank') || normalized.contains('transfer')) {
    return Icons.account_balance_outlined;
  }
  return Icons.payment_outlined;
}

Color? _parseColor(Object? value) {
  if (value is! String) return null;
  final hex = value.replaceFirst('#', '');
  if (hex.length != 6) return null;
  final colorValue = int.tryParse('FF$hex', radix: 16);
  return colorValue == null ? null : Color(colorValue);
}

BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
  gradient: AppTheme.cardGradientFor(context),
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: _borderColor(context)),
);

final _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);
final _dateFormat = DateFormat('EEE, d MMM yyyy · h:mm a');

Color _textColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textPrimary : AppTheme.lightTextPrimary;

Color _secondaryColor(BuildContext context) => AppTheme.isDark(context)
    ? AppTheme.textSecondary
    : AppTheme.lightTextSecondary;

Color _mutedColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textMuted : AppTheme.lightTextMuted;

Color _surfaceColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.card : AppTheme.lightCard;

Color _borderColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
