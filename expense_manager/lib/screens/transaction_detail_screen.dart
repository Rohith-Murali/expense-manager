import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icons.dart';
import '../services/dashboard_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';
import 'manage_categories_screen.dart';
import 'manage_payment_types_screen.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    required this.accountId,
    required this.transaction,
    this.repository,
    this.appLayoutBuilder,
    super.key,
  }) : isNewTransaction = false;

  const TransactionDetailScreen.newTransaction({
    required this.accountId,
    this.repository,
    this.appLayoutBuilder,
    super.key,
  }) : transaction = const AccountTransaction(
         id: '',
         type: 'expense',
         amount: 0,
         date: null,
         description: '',
         balanceAfter: 0,
       ),
       isNewTransaction = true;

  final String accountId;
  final AccountTransaction transaction;
  final TransactionDetailRepository? repository;
  final Widget Function(Widget child)? appLayoutBuilder;
  final bool isNewTransaction;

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
  Map<String, dynamic>? _destinationAccount;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _subcategories = [];
  List<Map<String, dynamic>> _paymentTypes = [];
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _suggestionTransactions = [];
  DateTime _date = DateTime.now();
  double _amount = 0;
  String _type = 'expense';
  String? _saveTransactionId;
  String? _formAccountId;
  String? _loadError;
  String? _lookupError;
  String? _actionError;
  String? _suggestionError;
  bool _isLoading = true;
  bool _hasLoadedDetails = false;
  bool _isEditing = false;
  bool _isLoadingLookups = false;
  bool _isLoadingSuggestions = false;
  bool _showDescriptionSuggestions = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isConfirmingDiscard = false;
  bool _allowPop = false;
  double _originalAmount = 0;
  DateTime? _originalDate;
  String _originalType = '';
  String _originalDescription = '';
  String _originalNotes = '';
  String? _originalCategoryId;
  String? _originalSubcategoryId;
  String? _originalPaymentTypeId;
  String? _originalCreditCardId;
  String? _originalDestinationAccountId;

  TransactionDetailRepository get _repository =>
      widget.repository ?? TransactionDetailService.instance;

  bool get _isTransfer => _type == 'transfer-in' || _type == 'transfer-out';
  bool get _isSharedExpense => _details['repaymentId'] != null;
  bool get _hasUnsavedChanges {
    final originalDate = _originalDate;
    return _hasLoadedDetails &&
        originalDate != null &&
        (_amount != _originalAmount ||
            !_date.isAtSameMomentAs(originalDate) ||
            _type != _originalType ||
            _descriptionController.text.trim() != _originalDescription ||
            _notesController.text.trim() != _originalNotes ||
            _entityId(_category?['_id']) != _originalCategoryId ||
            _entityId(_subcategory?['_id']) != _originalSubcategoryId ||
            _entityId(_paymentType?['_id']) != _originalPaymentTypeId ||
            _entityId(_creditCard?['_id']) != _originalCreditCardId ||
            ((_isTransfer || _originalType.startsWith('transfer')) &&
                _entityId(_destinationAccount?['_id']) !=
                    _originalDestinationAccountId));
  }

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

    if (widget.isNewTransaction) {
      final date = DateTime.now();
      setState(() {
        _details = {'accountId': widget.accountId};
        _saveTransactionId = null;
        _formAccountId = widget.accountId;
        _date = date;
        _amount = 0;
        _type = 'expense';
        _descriptionController.clear();
        _notesController.clear();
        _category = null;
        _subcategory = null;
        _paymentType = null;
        _creditCard = null;
        _destinationAccount = null;
        _originalAmount = 0;
        _originalDate = date;
        _originalType = 'expense';
        _originalDescription = '';
        _originalNotes = '';
        _originalCategoryId = null;
        _originalSubcategoryId = null;
        _originalPaymentTypeId = null;
        _originalCreditCardId = null;
        _originalDestinationAccountId = null;
        _suggestionTransactions = [];
        _suggestionError = null;
        _showDescriptionSuggestions = false;
        _isEditing = true;
        _hasLoadedDetails = true;
        _isLoading = false;
      });
      await Future.wait([
        _loadLookups(),
        if (!_isTransfer) _loadDescriptionSuggestions(),
      ]);
      return;
    }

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
        _destinationAccount = _entityWithFallback(details['toAccountId']);
        _formAccountId = _entityId(details['accountId']) ?? widget.accountId;
        _originalAmount = _amount;
        _originalDate = _date;
        _originalType = _type;
        _originalDescription = _descriptionController.text.trim();
        _originalNotes = _notesController.text.trim();
        _originalCategoryId = _entityId(details['categoryId']);
        _originalSubcategoryId = _entityId(details['subcategoryId']);
        _originalPaymentTypeId = _entityId(details['paymentTypeId']);
        _originalCreditCardId = _entityId(details['creditCardAccountId']);
        _originalDestinationAccountId = _entityId(details['toAccountId']);
        _isEditing = details['repaymentId'] == null;
        _hasLoadedDetails = true;
        _isLoading = false;
      });
      if (_isEditing) await _loadLookups();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadLookups() async {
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
      final accountsFuture = _repository.loadAccounts();
      if (_isTransfer) {
        final accounts = await accountsFuture;
        if (!mounted) return;
        setState(() {
          _accounts = accounts;
          _destinationAccount = _matchAccount(accounts, _destinationAccount);
        });
        return;
      }

      final results = await Future.wait<List<Map<String, dynamic>>>([
        _repository.loadCategories(accountId, _type),
        _repository.loadPaymentTypes(accountId, _type),
        accountsFuture,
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

  Future<void> _loadDescriptionSuggestions() async {
    final accountId = _formAccountId;
    if (accountId == null) return;
    setState(() {
      _isLoadingSuggestions = true;
      _suggestionError = null;
    });
    try {
      final transactions = await _repository.loadTransactions(
        accountId,
        limit: 1000,
      );
      if (!mounted) return;
      setState(() => _suggestionTransactions = transactions);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(
        () =>
            _suggestionError = 'Could not load transaction suggestions: $error',
      );
    } finally {
      if (mounted) setState(() => _isLoadingSuggestions = false);
    }
  }

  List<Map<String, dynamic>> get _matchingDescriptionSuggestions {
    final query = _descriptionController.text.trim().toLowerCase();
    if (!widget.isNewTransaction || _isTransfer || query.isEmpty) return [];

    final categoryIds = _categories
        .map((item) => _entityId(item['_id']))
        .whereType<String>()
        .toSet();
    final paymentTypeIds = _paymentTypes
        .map((item) => _entityId(item['_id']))
        .whereType<String>()
        .toSet();
    final creditCardIds = _accounts
        .where((account) => account['type'] == 'CREDIT_CARD')
        .map((account) => _entityId(account['_id']))
        .whereType<String>()
        .toSet();
    final orderedTransactions = [..._suggestionTransactions]
      ..sort((first, second) {
        final firstDate = _parseDate(first['date']) ?? DateTime(1900);
        final secondDate = _parseDate(second['date']) ?? DateTime(1900);
        return secondDate.compareTo(firstDate);
      });
    final seenDescriptions = <String>{};
    final suggestions = orderedTransactions.where((candidate) {
      final description = candidate['description'];
      final normalizedDescription = description is String
          ? description.trim().toLowerCase()
          : '';
      final categoryId = _entityId(candidate['categoryId']);
      final paymentTypeId = _entityId(candidate['paymentTypeId']);
      final creditCardId = _entityId(candidate['creditCardAccountId']);
      if (candidate['type'] != _type ||
          !normalizedDescription.contains(query) ||
          categoryId == null ||
          !categoryIds.contains(categoryId) ||
          (paymentTypeId != null && !paymentTypeIds.contains(paymentTypeId)) ||
          (creditCardId != null && !creditCardIds.contains(creditCardId)) ||
          (paymentTypeId == null && creditCardId == null) ||
          !seenDescriptions.add(normalizedDescription)) {
        return false;
      }
      return true;
    }).toList();
    return suggestions.take(5).toList();
  }

  Future<void> _selectDescriptionSuggestion(
    Map<String, dynamic> suggestion,
  ) async {
    final categoryId = _entityId(suggestion['categoryId']);
    if (categoryId == null) return;
    final category = _findOptionById(_categories, categoryId);
    if (category == null) return;

    final subcategorySelection = _entityWithFallback(
      suggestion['subcategoryId'],
    );
    final paymentTypeId = _entityId(suggestion['paymentTypeId']);
    final creditCardId = _entityId(suggestion['creditCardAccountId']);
    final paymentType = creditCardId == null
        ? _findOptionById(_paymentTypes, paymentTypeId)
        : null;
    final creditCard = _findOptionById(_accounts, creditCardId);

    setState(() {
      _descriptionController.text = suggestion['description'] as String;
      _category = category;
      _subcategory = subcategorySelection;
      _paymentType = paymentType;
      _creditCard = creditCard;
      _showDescriptionSuggestions = false;
      _lookupError = null;
      _actionError = null;
    });

    try {
      final accountId = _formAccountId;
      if (accountId == null) return;
      final subcategories = await _repository.loadSubcategories(
        accountId,
        categoryId,
      );
      if (!mounted || _entityId(_category?['_id']) != categoryId) return;
      setState(() {
        _subcategories = subcategories;
        _subcategory = _matchOption(subcategories, subcategorySelection);
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _lookupError = error.toString());
    }
  }

  Future<void> _selectType(String value) async {
    final nextType = value == 'transfer' ? 'transfer-out' : value;
    if (_isSharedExpense ||
        _isLoadingLookups ||
        _isSaving ||
        nextType == _type) {
      return;
    }

    setState(() {
      _type = nextType;
      _category = null;
      _subcategory = null;
      _paymentType = null;
      _creditCard = null;
      _categories = [];
      _subcategories = [];
      _paymentTypes = [];
      _lookupError = null;
      _actionError = null;
    });
    await _loadLookups();
  }

  Future<void> _selectDestinationAccount() async {
    final sourceAccountId = _formAccountId;
    final options = _accounts
        .where((account) => _entityId(account['_id']) != sourceAccountId)
        .toList();
    final option = await _chooseOption(
      title: 'Select destination account',
      options: options,
      selectedId: _entityId(_destinationAccount?['_id']),
    );
    if (option != null && mounted) {
      setState(() => _destinationAccount = option);
    }
  }

  Future<Map<String, dynamic>?> _chooseOption({
    required String title,
    required List<Map<String, dynamic>> options,
    String? selectedId,
    String? addLabel,
    VoidCallback? onAdd,
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final dialogHeight = (MediaQuery.sizeOf(context).height * .52)
            .clamp(280.0, 420.0)
            .toDouble();
        return Dialog(
          backgroundColor: theme.colorScheme.surface,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 24,
          ),
          child: SizedBox(
            width: 360,
            height: dialogHeight,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleMedium),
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
                  child: options.isEmpty && onAdd == null
                      ? Center(
                          child: Text(
                            'No options available.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      : ListView.separated(
                          itemCount: options.length + (onAdd == null ? 0 : 1),
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: theme.dividerColor,
                            indent: 18,
                            endIndent: 18,
                          ),
                          itemBuilder: (context, index) {
                            if (onAdd != null && index == 0) {
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                leading: Icon(
                                  Icons.add_circle_outline,
                                  color: theme.colorScheme.primary,
                                ),
                                title: Text(
                                  addLabel!,
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                dense: true,
                                visualDensity: VisualDensity.compact,
                                onTap: () {
                                  Navigator.pop(context);
                                  onAdd();
                                },
                              );
                            }
                            final optionIndex = index - (onAdd == null ? 0 : 1);
                            final option = options[optionIndex];
                            final id = option['_selectionId'] is String
                                ? option['_selectionId'] as String
                                : _entityId(option['_id']);
                            final selected = id != null && id == selectedId;
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              selected: selected,
                              selectedTileColor: theme.colorScheme.primary
                                  .withValues(alpha: .08),
                              leading: _OptionIcon(option: option),
                              title: Text(
                                option['name'] is String
                                    ? option['name'] as String
                                    : 'Unnamed',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              trailing: selected
                                  ? Icon(
                                      Icons.check_circle,
                                      color: theme.colorScheme.primary,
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
        );
      },
    );
  }

  Future<void> _selectCategory() async {
    final option = await _chooseOption(
      title: 'Select category',
      options: _categories,
      selectedId: _entityId(_category?['_id']),
      addLabel: 'Add category',
      onAdd: _addCategory,
    );
    if (option == null || !mounted) return;
    await _applyCategory(option);
  }

  Future<void> _applyCategory(Map<String, dynamic> option) async {
    if (!mounted) return;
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

  Future<void> _addCategory() async {
    final accountId = _formAccountId;
    if (accountId == null) return;
    final existingIds = _categories
        .map((item) => _entityId(item['_id']))
        .toSet();
    Map<String, dynamic>? addedCategory;
    await ManageCategoriesScreen.showAddCategoryDialog(
      context,
      accountId: accountId,
      type: _type,
      onSaved: () async {
        try {
          final categories = await _repository.loadCategories(accountId, _type);
          if (!mounted) return;
          addedCategory = _findNewOption(categories, existingIds);
          setState(() {
            _categories = categories;
            _lookupError = null;
          });
        } on Exception catch (error) {
          if (mounted) setState(() => _lookupError = error.toString());
        }
      },
    );
    if (addedCategory != null && mounted) {
      await _applyCategory(addedCategory!);
    }
  }

  Future<void> _selectSubcategory() async {
    if (_category == null) return;
    final option = await _chooseOption(
      title: 'Select subcategory',
      options: _subcategories,
      selectedId: _entityId(_subcategory?['_id']),
      addLabel: 'Add subcategory',
      onAdd: _addSubcategory,
    );
    if (option != null && mounted) {
      setState(() => _subcategory = option);
    }
  }

  Future<void> _addSubcategory() async {
    final accountId = _formAccountId;
    final categoryId = _entityId(_category?['_id']);
    if (accountId == null || categoryId == null) return;
    final existingIds = _subcategories
        .map((item) => _entityId(item['_id']))
        .toSet();
    Map<String, dynamic>? addedSubcategory;
    await ManageCategoriesScreen.showAddSubcategoryDialog(
      context,
      accountId: accountId,
      categoryId: categoryId,
      parentCategoryName: _entityName(_category),
      parentCategoryColor: _entityColorString(_category),
      onSaved: () async {
        try {
          final subcategories = await _repository.loadSubcategories(
            accountId,
            categoryId,
          );
          if (!mounted) return;
          addedSubcategory = _findNewOption(subcategories, existingIds);
          setState(() {
            _subcategories = subcategories;
            _lookupError = null;
          });
        } on Exception catch (error) {
          if (mounted) setState(() => _lookupError = error.toString());
        }
      },
    );
    if (addedSubcategory != null && mounted) {
      setState(() => _subcategory = addedSubcategory);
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
      addLabel: 'Add payment type',
      onAdd: _addPaymentType,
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

  Future<void> _addPaymentType() async {
    final accountId = _formAccountId;
    if (accountId == null) return;
    final existingIds = _paymentTypes
        .map((item) => _entityId(item['_id']))
        .toSet();
    Map<String, dynamic>? addedPaymentType;
    await ManagePaymentTypesScreen.showAddDialog(
      context,
      accountId: accountId,
      type: _type,
      onSaved: () async {
        try {
          final paymentTypes = await _repository.loadPaymentTypes(
            accountId,
            _type,
          );
          if (!mounted) return;
          addedPaymentType = _findNewOption(paymentTypes, existingIds);
          setState(() {
            _paymentTypes = paymentTypes;
            _lookupError = null;
          });
        } on Exception catch (error) {
          if (mounted) setState(() => _lookupError = error.toString());
        }
      },
    );
    if (addedPaymentType != null && mounted) {
      setState(() {
        _paymentType = addedPaymentType;
        _creditCard = null;
      });
    }
  }

  Future<void> _selectDateTime() async {
    final pickerTheme = _dateTimePickerTheme(context);
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(data: pickerTheme, child: child!),
    );
    if (selectedDate == null || !mounted) return;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
      builder: (context, child) => Theme(data: pickerTheme, child: child!),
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
    if (_isTransfer && _entityId(_destinationAccount?['_id']) == null) {
      setState(
        () => _actionError = 'Choose a destination account before saving.',
      );
      return;
    }
    if (_isTransfer &&
        _entityId(_destinationAccount?['_id']) == _formAccountId) {
      setState(
        () => _actionError =
            'Choose a destination account different from the source.',
      );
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
        payload['toAccountId'] = _entityId(_destinationAccount?['_id']);
      } else {
        payload['categoryId'] = _entityId(_category?['_id']);
        payload['subcategoryId'] = _entityId(_subcategory?['_id']);
        payload['paymentTypeId'] = _entityId(_paymentType?['_id']);
        payload['creditCardAccountId'] = _entityId(_creditCard?['_id']);
      }

      if (widget.isNewTransaction) {
        await _repository.createTransaction(widget.accountId, payload);
      } else {
        await _repository.updateTransaction(
          widget.accountId,
          _saveTransactionId ?? widget.transaction.id,
          payload,
        );
      }
      if (mounted) _popWithResult(true);
    } on Exception catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmDiscardChanges() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text(
          'Your edits have not been saved. Do you want to discard them?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _discardAndPop() async {
    if (_isConfirmingDiscard || _isSaving) return;
    _isConfirmingDiscard = true;
    late final bool shouldDiscard;
    try {
      shouldDiscard = !_hasUnsavedChanges || await _confirmDiscardChanges();
    } finally {
      _isConfirmingDiscard = false;
    }
    if (!shouldDiscard || !mounted) return;
    _popWithResult(false);
  }

  void _popWithResult(bool result) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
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
      if (mounted) _popWithResult(true);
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
    final categoryName =
        _entityName(_category) ?? (_isEditing ? 'Choose category' : '—');
    final subcategoryName =
        _entityName(_subcategory) ?? (_isEditing ? 'Choose subcategory' : '—');
    final paymentName =
        _entityName(_creditCard) ??
        _entityName(_paymentType) ??
        (_isTransfer
            ? 'Bank transfer'
            : _isEditing
            ? 'Choose payment type'
            : widget.transaction.paymentType ?? '—');

    final page = Scaffold(
      appBar: AppBar(
        leadingWidth: 40,
        leading: CompactBackButton(
          tooltip: 'Back',
          size: 32,
          onPressed: () {
            Navigator.of(context).maybePop();
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isNewTransaction
                  ? 'New Transaction'
                  : 'Transaction Details',
            ),
            Text(
              widget.isNewTransaction
                  ? 'Add a transaction to this account.'
                  : 'Review and update transaction details.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (_hasLoadedDetails && !widget.isNewTransaction)
            IconButton(
              tooltip: 'Delete transaction',
              onPressed: _isDeleting ? null : _confirmDelete,
              color: AppTheme.expenseFor(context),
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
                  _TransactionTypeBar(
                    type: _type,
                    color: transactionColor,
                    enabled:
                        _isEditing &&
                        !_isSharedExpense &&
                        !_isLoadingLookups &&
                        !_isSaving,
                    onChanged: _selectType,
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
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : _save,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check, size: 18),
                            label: Text(
                              _isSaving
                                  ? widget.isNewTransaction
                                        ? 'Creating...'
                                        : 'Saving...'
                                  : widget.isNewTransaction
                                  ? 'Create transaction'
                                  : 'Save changes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving ? null : _discardAndPop,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Cancel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13),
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
                  ],
                ],
              ),
            ),
    );
    return PopScope<Object?>(
      canPop: _allowPop || !_isEditing || !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_allowPop && _isEditing && _hasUnsavedChanges) {
          _discardAndPop();
        }
      },
      child: widget.appLayoutBuilder?.call(page) ?? page,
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReadOnlyField(
            label: 'Amount',
            value: _currencyFormat.format(_amount),
          ),
          const SizedBox(height: 12),
          _ReadOnlyField(
            label: 'Date & time',
            value: _dateFormat.format(_date),
          ),
          if (!_isTransfer) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ReadOnlyField(
                    label: 'Category',
                    value: categoryName,
                    icon: _categoryIcon(_category?['icon']),
                    iconColor: _parseColor(_category?['color']),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ReadOnlyField(
                    label: 'Subcategory',
                    value: subcategoryName,
                    icon: _subcategory == null
                        ? null
                        : _categoryIcon(_subcategory?['icon']),
                    iconColor: _parseColor(_subcategory?['color']),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ReadOnlyField(
              label: 'Payment type',
              value: paymentName,
              icon: _paymentIcon(
                _creditCard?['icon'] ?? _paymentType?['icon'],
                paymentName,
              ),
              iconColor: _parseColor(
                _creditCard?['color'] ?? _paymentType?['color'],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            _ReadOnlyField(
              label: 'From account',
              value: _entityName(account) ?? widget.accountId,
            ),
            const SizedBox(height: 12),
            _ReadOnlyField(
              label: 'To account',
              value: _entityName(destination) ?? '—',
            ),
          ],
          const SizedBox(height: 12),
          _ReadOnlyField(
            label: 'Description',
            value: _descriptionController.text.trim().isEmpty
                ? 'No description'
                : _descriptionController.text.trim(),
          ),
          if (_notesController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _ReadOnlyField(label: 'Notes', value: _notesController.text.trim()),
          ],
          const SizedBox(height: 12),
          _ReadOnlyField(
            label: 'Balance after transaction',
            value: _currencyFormat.format(balance),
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditField(
            label: 'Amount',
            value: '₹ ${_formatCalculation(_amount)}',
            icon: Icons.currency_rupee,
            trailingIcon: Icons.calculate_outlined,
            onPressed: _showCalculator,
          ),
          const SizedBox(height: 14),
          _EditField(
            label: 'Date & time',
            value: _dateFormat.format(_date),
            icon: Icons.calendar_month_outlined,
            trailingIcon: Icons.calendar_month_outlined,
            onPressed: _selectDateTime,
          ),
          if (!_isTransfer) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _EditField(
                    label: 'Category',
                    value: categoryName,
                    icon: _categoryIcon(_category?['icon']),
                    iconColor: _parseColor(_category?['color']),
                    onPressed: _isLoadingLookups ? null : _selectCategory,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _EditField(
                    label: 'Subcategory',
                    value: subcategoryName,
                    icon: _subcategory == null
                        ? Icons.expand_more
                        : _categoryIcon(_subcategory?['icon']),
                    iconColor: _parseColor(_subcategory?['color']),
                    onPressed: _category == null || _isLoadingLookups
                        ? null
                        : _selectSubcategory,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _EditField(
              label: 'Payment type',
              value: paymentName,
              icon: _paymentIcon(
                _creditCard?['icon'] ?? _paymentType?['icon'],
                paymentName,
              ),
              iconColor: _parseColor(
                _creditCard?['color'] ?? _paymentType?['color'],
              ),
              onPressed: _isLoadingLookups ? null : _selectPaymentType,
            ),
          ] else ...[
            const SizedBox(height: 14),
            _EditField(
              label: 'To account',
              value:
                  _entityName(_destinationAccount) ??
                  'Choose destination account',
              icon: Icons.account_balance_outlined,
              onPressed: _isLoadingLookups ? null : _selectDestinationAccount,
            ),
          ],
          const SizedBox(height: 14),
          TapRegion(
            onTapOutside: (_) {
              if (_showDescriptionSuggestions) {
                setState(() => _showDescriptionSuggestions = false);
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Description',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  onTap: () {
                    if (!_showDescriptionSuggestions) {
                      setState(() => _showDescriptionSuggestions = true);
                    }
                  },
                  onChanged: (_) =>
                      setState(() => _showDescriptionSuggestions = true),
                  decoration: _textFieldDecoration(
                    context,
                    hintText: 'Enter description',
                  ),
                ),
                if (widget.isNewTransaction &&
                    !_isTransfer &&
                    _showDescriptionSuggestions &&
                    _descriptionController.text.trim().isNotEmpty)
                  _buildDescriptionSuggestions(context),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Notes', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          TextField(
            controller: _notesController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: _textFieldDecoration(context, hintText: 'Add notes...'),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSuggestions(BuildContext context) {
    final theme = Theme.of(context);
    final suggestions = _matchingDescriptionSuggestions;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Text(
                'Suggested transactions',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_isLoadingSuggestions)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text('Loading suggestions...'),
                  ],
                ),
              )
            else if (_suggestionError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Text(
                  'Suggestions are unavailable.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else if (suggestions.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Text(
                  'No matching transactions',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: suggestions.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: theme.dividerColor,
                    indent: 12,
                    endIndent: 12,
                  ),
                  itemBuilder: (context, index) {
                    final suggestion = suggestions[index];
                    final categoryId = _entityId(suggestion['categoryId']);
                    final subcategoryId = _entityId(
                      suggestion['subcategoryId'],
                    );
                    final paymentTypeId = _entityId(
                      suggestion['paymentTypeId'],
                    );
                    final creditCardId = _entityId(
                      suggestion['creditCardAccountId'],
                    );
                    final categoryName =
                        _entityName(_asMap(suggestion['categoryId'])) ??
                        _entityName(_findOptionById(_categories, categoryId)) ??
                        'Category';
                    final subcategoryName =
                        _entityName(_asMap(suggestion['subcategoryId'])) ??
                        _entityName(
                          _findOptionById(_subcategories, subcategoryId),
                        );
                    final paymentName =
                        _entityName(
                          _asMap(suggestion['creditCardAccountId']),
                        ) ??
                        _entityName(_findOptionById(_accounts, creditCardId)) ??
                        _entityName(_asMap(suggestion['paymentTypeId'])) ??
                        _entityName(
                          _findOptionById(_paymentTypes, paymentTypeId),
                        ) ??
                        'Payment mode';
                    final details = [
                      categoryName,
                      ?subcategoryName,
                      paymentName,
                    ].join(' · ');
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      dense: true,
                      title: Text(
                        suggestion['description'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => _selectDescriptionSuggestion(suggestion),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTypeBar extends StatelessWidget {
  const _TransactionTypeBar({
    required this.type,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });

  final String type;
  final Color color;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedType = type.startsWith('transfer')
        ? 'transfer'
        : type == 'income'
        ? 'income'
        : 'expense';
    const options = [
      ('expense', 'Expense', Icons.shopping_cart_outlined),
      ('income', 'Income', Icons.south_outlined),
      ('transfer', 'Transfer', Icons.swap_horiz),
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          for (final (value, label, icon) in options)
            Expanded(
              child: Material(
                color: value == selectedType
                    ? color.withValues(alpha: .12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: enabled ? () => onChanged(value) : null,
                  borderRadius: BorderRadius.circular(11),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 17,
                          color: value == selectedType
                              ? color
                              : _secondaryColor(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: value == selectedType
                                  ? color
                                  : _secondaryColor(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    this.icon,
    this.iconColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _fieldFillColor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _borderColor(context)),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: iconColor ?? AppTheme.primaryFor(context),
                ),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.label,
    required this.value,
    required this.icon,
    this.trailingIcon,
    this.iconColor,
    required this.onPressed,
  });

  final String label;
  final String value;
  final IconData icon;
  final IconData? trailingIcon;
  final Color? iconColor;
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
            foregroundColor: _textColor(context),
            side: BorderSide(color: _borderColor(context)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: iconColor ?? AppTheme.primaryFor(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _textColor(context)),
                ),
              ),
              Icon(
                trailingIcon ?? Icons.expand_more,
                size: 18,
                color: AppTheme.primaryFor(context),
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
      text: _formatCalculation(widget.initialValue),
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
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              textAlign: TextAlign.right,
              style: theme.textTheme.headlineSmall,
              decoration: const InputDecoration(
                labelText: 'Calculation',
                prefixText: '₹ ',
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _append('='),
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
                      backgroundColor: button == '='
                          ? AppTheme.primaryFor(context).withValues(alpha: .1)
                          : _surfaceColor(context),
                      foregroundColor: button == '='
                          ? AppTheme.primaryFor(context)
                          : const {'C', '⌫'}.contains(button)
                          ? _secondaryColor(context)
                          : _textColor(context),
                      side: BorderSide(color: _borderColor(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      button,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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
    amount.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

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

Map<String, dynamic>? _findOptionById(
  List<Map<String, dynamic>> options,
  String? id,
) {
  if (id == null) return null;
  for (final option in options) {
    if (_entityId(option['_id']) == id) return option;
  }
  return null;
}

Map<String, dynamic>? _findNewOption(
  List<Map<String, dynamic>> options,
  Set<String?> existingIds,
) {
  for (final option in options) {
    final id = _entityId(option['_id']);
    if (id != null && !existingIds.contains(id)) return option;
  }
  return null;
}

String? _entityName(Map<String, dynamic>? value) {
  final name = value?['name'];
  return name is String && name.isNotEmpty ? name : null;
}

String? _entityColorString(Map<String, dynamic>? value) {
  final color = value?['color'];
  return color is String ? color : null;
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

IconData _categoryIcon(Object? identifier) =>
    AppIcons.iconData(identifier is String ? identifier : null);

IconData _paymentIcon(Object? identifier, String label) {
  final key = identifier is String
      ? identifier
      : AppIcons.defaultForPaymentType(label);
  return AppIcons.iconData(key);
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

InputDecoration _textFieldDecoration(
  BuildContext context, {
  required String hintText,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: _borderColor(context)),
  );
  return InputDecoration(
    hintText: hintText,
    filled: true,
    fillColor: _fieldFillColor(context),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppTheme.primaryFor(context), width: 1.5),
    ),
  );
}

ThemeData _dateTimePickerTheme(BuildContext context) {
  final theme = Theme.of(context);
  final isDark = AppTheme.isDark(context);
  final pickerSurface = isDark
      ? AppTheme.backgroundTertiary
      : AppTheme.lightBackgroundSecondary;
  final headerColor = isDark ? AppTheme.cardElevated : AppTheme.primaryDark;
  return theme.copyWith(
    datePickerTheme: DatePickerThemeData(
      backgroundColor: theme.colorScheme.surface,
      headerBackgroundColor: headerColor,
      headerForegroundColor: isDark ? AppTheme.textPrimary : Colors.white,
      todayBorder: BorderSide(color: theme.colorScheme.primary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: theme.colorScheme.surface,
      dialBackgroundColor: pickerSurface,
      dialHandColor: theme.colorScheme.primary,
      dialTextColor: theme.colorScheme.onSurface,
      hourMinuteColor: pickerSurface,
      hourMinuteTextColor: theme.colorScheme.onSurface,
      dayPeriodColor: pickerSurface,
      dayPeriodTextColor: theme.colorScheme.onSurface,
      entryModeIconColor: theme.colorScheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
  );
}

Color _fieldFillColor(BuildContext context) => AppTheme.isDark(context)
    ? AppTheme.backgroundSecondary
    : AppTheme.lightBackgroundSecondary;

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

Color _surfaceColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.card : AppTheme.lightCard;

Color _borderColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
