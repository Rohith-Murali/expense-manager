import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/account_service.dart';
import '../services/repayment_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';

class RepaymentsScreen extends StatefulWidget {
  const RepaymentsScreen({
    required this.onBack,
    this.appLayoutBuilder,
    super.key,
  });

  final VoidCallback onBack;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<RepaymentsScreen> createState() => _RepaymentsScreenState();
}

class _RepaymentsScreenState extends State<RepaymentsScreen> {
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _personalShare = TextEditingController();
  final _notes = TextEditingController();
  final _date = TextEditingController();
  final List<_ParticipantFields> _participants = [_ParticipantFields()];
  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  List<RepaymentRecord> _repayments = [];
  List<ManagedAccount> _accounts = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _subcategories = [];
  List<Map<String, dynamic>> _paymentTypes = [];
  ManagedAccount? _account;
  Map<String, dynamic>? _category;
  Map<String, dynamic>? _subcategory;
  Map<String, dynamic>? _paymentType;
  ManagedAccount? _creditCard;
  bool _noPersonalShare = false;
  bool _showForm = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<ManagedAccount> get _spendingAccounts => _accounts
      .where((account) => account.type == 'CASH' || account.type == 'BANK')
      .toList();
  List<ManagedAccount> get _cards =>
      _accounts.where((account) => account.type == 'CREDIT_CARD').toList();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date.text = _dateValue(now);
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _personalShare.dispose();
    _notes.dispose();
    _date.dispose();
    for (final participant in _participants) {
      participant.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        RepaymentService.instance.loadRepayments(),
        AccountService.instance.loadAccounts(),
      ]);
      final accounts = results[1] as List<ManagedAccount>;
      if (!mounted) return;
      setState(() {
        _repayments = results[0] as List<RepaymentRecord>;
        _accounts = accounts;
        _account ??= _spendingAccounts.firstOrNull;
        _loading = false;
      });
      if (_account != null) await _loadExpenseLookups(_account!.id);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadExpenseLookups(String accountId) async {
    try {
      final service = TransactionDetailService.instance;
      final results = await Future.wait([
        service.loadCategories(accountId, 'expense'),
        service.loadPaymentTypes(accountId, 'expense'),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = results[0];
        _paymentTypes = results[1];
        _category =
            _find(_categories, _category?['_id']) ?? _categories.firstOrNull;
        _paymentType =
            _find(_paymentTypes, _paymentType?['_id']) ??
            _paymentTypes.firstOrNull;
        _subcategory = null;
        _subcategories = [];
      });
      if (_category?['_id'] != null) {
        await _loadSubcategories(_category!['_id'].toString());
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _loadSubcategories(String categoryId) async {
    if (_account == null) return;
    try {
      final rows = await TransactionDetailService.instance.loadSubcategories(
        _account!.id,
        categoryId,
      );
      if (!mounted) return;
      setState(() {
        _subcategories = rows;
        _subcategory =
            rows.firstWhereOrNull(
              (item) =>
                  item['_id']?.toString() == _subcategory?['_id']?.toString(),
            ) ??
            rows.firstWhereOrNull(
              (item) => (item['name'] as String? ?? '').toLowerCase() == 'none',
            );
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _selectAccount() async {
    final selected = await _chooseMap(
      'Paid from',
      _spendingAccounts
          .map(
            (account) => {
              '_id': account.id,
              'name': account.name,
              'subtitle': account.type,
            },
          )
          .toList(),
    );
    if (selected == null) return;
    final account = _spendingAccounts.firstWhere(
      (item) => item.id == selected['_id'],
    );
    setState(() {
      _account = account;
      _category = null;
      _subcategory = null;
      _paymentType = null;
      _creditCard = null;
    });
    await _loadExpenseLookups(account.id);
  }

  Future<void> _selectCategory() async {
    final selected = await _chooseMap('Category', _categories);
    if (selected == null) return;
    setState(() {
      _category = selected;
      _subcategory = null;
    });
    await _loadSubcategories(selected['_id'].toString());
  }

  Future<void> _selectSubcategory() async {
    final selected = await _chooseMap('Subcategory', _subcategories);
    if (selected != null) setState(() => _subcategory = selected);
  }

  Future<void> _selectPaymentType() async {
    final rows = [
      ..._paymentTypes.map((item) => {...item, '_kind': 'payment'}),
      ..._cards.map(
        (item) => {'_id': item.id, 'name': item.name, '_kind': 'card'},
      ),
    ];
    final selected = await _chooseMap('Payment type', rows);
    if (selected == null) return;
    if (selected['_kind'] == 'card') {
      setState(() {
        _creditCard = _cards.firstWhere((item) => item.id == selected['_id']);
        _paymentType = null;
      });
    } else {
      setState(() {
        _paymentType = selected;
        _creditCard = null;
      });
    }
  }

  Future<void> _selectDate() async {
    final initial = DateTime.tryParse(_date.text) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time != null) {
      _date.text = _dateValue(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      );
    }
    setState(() {});
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amount.text) ?? 0;
    final personal = _noPersonalShare
        ? 0
        : (double.tryParse(_personalShare.text) ?? -1);
    final participantNames = _participants
        .map((item) => item.name.text.trim())
        .toList();
    final participantAmounts = _participants
        .map((item) => double.tryParse(item.amount.text) ?? 0)
        .toList();
    final participants = [
      for (var i = 0; i < participantNames.length; i++)
        {'name': participantNames[i], 'amount': participantAmounts[i]},
    ];
    final participantTotal = participantAmounts.fold<double>(
      0,
      (sum, item) => sum + item,
    );
    if (_account == null ||
        _category == null ||
        (_paymentType == null && _creditCard == null) ||
        amount <= 0 ||
        personal < 0 ||
        participantNames.any((name) => name.isEmpty) ||
        participantAmounts.any((value) => value <= 0) ||
        (personal + participantTotal - amount).abs() > .005) {
      setState(
        () => _error =
            'Enter valid shares whose total equals the full payment amount.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await TransactionDetailService.instance.createTransaction(_account!.id, {
        'type': 'expense',
        'amount': amount,
        'date': (DateTime.tryParse(_date.text) ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
        'description': _title.text.trim(),
        'notes': _notes.text.trim(),
        'categoryId': _category!['_id'],
        'subcategoryId': _subcategory?['_id'],
        'paymentTypeId': _creditCard == null ? _paymentType!['_id'] : null,
        'creditCardAccountId': _creditCard?.id,
        'sharedPayment': {
          'personalShare': personal,
          'participants': participants,
        },
      });
      _clearForm();
      if (mounted) setState(() => _showForm = false);
      await _load();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _clearForm() {
    _title.clear();
    _amount.clear();
    _personalShare.clear();
    _notes.clear();
    _date.text = _dateValue(DateTime.now());
    for (final participant in _participants) {
      participant.dispose();
    }
    _participants
      ..clear()
      ..add(_ParticipantFields());
    _noPersonalShare = false;
  }

  Future<void> _recordReceipt(RepaymentRecord repayment) async {
    final pendingParticipants = repayment.participants
        .where((item) => item.pending > 0)
        .toList();
    if (pendingParticipants.isEmpty || _spendingAccounts.isEmpty) {
      setState(
        () => _error = 'Add a cash or bank account and a participant with an outstanding balance.',
      );
      return;
    }
    final amountController = TextEditingController(
      text: pendingParticipants.first.pending.toStringAsFixed(2),
    );
    final notesController = TextEditingController();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        var participantId = pendingParticipants.first.id;
        var accountId = _spendingAccounts.first.id;
        var date = DateTime.now();
        String? validationError;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedParticipant = pendingParticipants.firstWhere(
              (item) => item.id == participantId,
            );
            return AlertDialog(
              title: const Text('Record repayment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      repayment.title.isEmpty
                          ? 'Shared expense'
                          : repayment.title,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: accountId,
                      decoration: const InputDecoration(
                        labelText: 'Received into account',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                      items: _spendingAccounts
                          .map(
                            (account) => DropdownMenuItem(
                              value: account.id,
                              child: Text('${account.name} · ${account.type}'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => accountId = value!),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: participantId,
                      decoration: const InputDecoration(
                        labelText: 'Repayment from person',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: pendingParticipants
                          .map(
                            (person) => DropdownMenuItem(
                              value: person.id,
                              child: Text(
                                '${person.name} · pending ${_money.format(person.pending)}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        final person = pendingParticipants.firstWhere(
                          (item) => item.id == value,
                        );
                        setDialogState(() {
                          participantId = value;
                          amountController.text = person.pending
                              .toStringAsFixed(2);
                          validationError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount received',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        helperText:
                            'Up to ${_money.format(selectedParticipant.pending)}',
                        errorText: validationError,
                      ),
                      onChanged: (_) =>
                          setDialogState(() => validationError = null),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      readOnly: true,
                      controller: TextEditingController(
                        text: DateFormat.yMMMd().format(date),
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Received on',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: this.context,
                          initialDate: date,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setDialogState(() => date = picked);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      maxLength: 300,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final amount = double.tryParse(amountController.text) ?? 0;
                    if (amount <= 0 || amount > selectedParticipant.pending) {
                      setDialogState(
                        () => validationError =
                            'Enter an amount up to ${_money.format(selectedParticipant.pending)}.',
                      );
                      return;
                    }
                    Navigator.pop(dialogContext, {
                      'participantId': participantId,
                      'destinationAccountId': accountId,
                      'amount': amount,
                      'date': DateFormat('yyyy-MM-dd').format(date),
                      'notes': notesController.text.trim(),
                    });
                  },
                  child: const Text('Record repayment'),
                ),
              ],
            );
          },
        );
      },
    );
    amountController.dispose();
    notesController.dispose();
    if (result == null) return;
    try {
      setState(() => _saving = true);
      await RepaymentService.instance.createReceipt(repayment.id, result);
      await _load();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(RepaymentRecord repayment) async {
    final confirmed = await _confirm(
      'Delete shared payment?',
      'The original expense will remain.',
    );
    if (!confirmed) return;
    try {
      setState(() => _saving = true);
      await RepaymentService.instance.deleteRepayment(repayment.id);
      await _load();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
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
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false;

  Future<Map<String, dynamic>?> _chooseMap(
    String title,
    List<Map<String, dynamic>> rows,
  ) async => showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ...rows.map(
            (row) => Material(
              color: Theme.of(context).colorScheme.surface,
              child: InkWell(
                onTap: () => Navigator.pop(context, row),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(row['name'] as String? ?? 'Unnamed'),
                      ),
                      if (row['subtitle'] != null)
                        Text(
                          row['subtitle'].toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _picker(
    String label,
    String value,
    VoidCallback onTap, {
    bool enabled = true,
  }) => InkWell(
    onTap: enabled ? onTap : null,
    borderRadius: BorderRadius.circular(13),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.expand_more),
        enabled: enabled,
      ),
      child: Text(
        value.isEmpty ? 'Select $label' : value,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ),
  );

  Widget _form() => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'New shared payment',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Only your personal share affects budgets.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        _picker('Paid from', _account?.name ?? '', _selectAccount),
        const SizedBox(height: 12),
        _picker(
          'Category',
          _category?['name'] as String? ?? '',
          _selectCategory,
          enabled: _account != null,
        ),
        const SizedBox(height: 12),
        _picker(
          'Subcategory',
          _subcategory?['name'] as String? ?? '',
          _selectSubcategory,
          enabled: _subcategories.isNotEmpty,
        ),
        const SizedBox(height: 12),
        _picker(
          'Payment type',
          _creditCard?.name ?? _paymentType?['name'] as String? ?? '',
          _selectPaymentType,
          enabled: _account != null,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'What was paid for?'),
        ),
        const SizedBox(height: 12),
        _picker('Date and time', _date.text, _selectDate),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Full amount paid'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _personalShare,
          enabled: !_noPersonalShare,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Your personal share'),
        ),
        Row(
          children: [
            Checkbox(
              value: _noPersonalShare,
              onChanged: (value) => setState(() {
                _noPersonalShare = value ?? false;
                if (_noPersonalShare) _personalShare.text = '0';
              }),
            ),
            const Expanded(child: Text('I have no personal share (₹0)')),
          ],
        ),
        TextField(
          controller: _notes,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Notes (optional)'),
        ),
        const SizedBox(height: 12),
        Text(
          "Other people's shares",
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ..._participants.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: entry.value.name,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: entry.value.amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Share amount',
                    ),
                  ),
                ),
                if (_participants.length > 1)
                  IconButton(
                    onPressed: () => setState(() {
                      entry.value.dispose();
                      _participants.removeAt(entry.key);
                    }),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
              ],
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () =>
              setState(() => _participants.add(_ParticipantFields())),
          icon: const Icon(Icons.add),
          label: const Text('Add person'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _saving ? null : _submit,
          icon: const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Saving…' : 'Save shared payment'),
        ),
      ],
    ),
  );

  Widget _repaymentCard(RepaymentRecord repayment) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    repayment.title.isEmpty
                        ? 'Shared expense'
                        : repayment.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (repayment.date != null)
                    Text(
                      DateFormat.yMMMd().format(repayment.date!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              onPressed: _saving ? null : () => _delete(repayment),
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _metric('Total', repayment.totalAmount),
            _metric('Your share', repayment.personalShare),
            _metric(
              'Received',
              repayment.totalRepaid,
              color: AppTheme.incomeFor(context),
            ),
            _metric(
              'Pending',
              repayment.totalPending,
              color: AppTheme.warningFor(context),
            ),
          ],
        ),
        const Divider(height: 18),
        ...repayment.participants.map(
          (participant) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryFor(context).withValues(alpha: .15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_outline,
                    color: AppTheme.primaryFor(context),
                    size: 17,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${participant.name}  ·  ${_money.format(participant.amount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  participant.pending > 0
                      ? 'Pending ${_money.format(participant.pending)}'
                      : 'Settled',
                  style: TextStyle(
                    color: participant.pending > 0
                        ? AppTheme.warningFor(context)
                        : AppTheme.incomeFor(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (repayment.totalPending > 0)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _recordReceipt(repayment),
              icon: const Icon(Icons.payments_outlined, size: 17),
              label: const Text('Record repayment'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(38),
                padding: const EdgeInsets.symmetric(vertical: 6),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _metric(String label, double value, {Color? color}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
      ),
      Text(
        _money.format(value),
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: color, fontSize: 13),
      ),
    ],
  );
  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: AppTheme.cardGradientFor(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderFor(context)),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final body = _loading && _repayments.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              children: [
                Row(
                  children: [
                    CompactBackButton(
                      onPressed: widget.onBack,
                      tooltip: 'Back',
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Repayments',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _showForm = !_showForm),
                      icon: Icon(
                        _showForm ? Icons.close : Icons.add_circle_outline,
                        color: AppTheme.primaryFor(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Track shared expenses and money received back.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _card(
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_showForm) ...[const SizedBox(height: 16), _form()],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Shared payments',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (_repayments.isNotEmpty)
                      Text(
                        '${_repayments.length}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_repayments.isEmpty)
                  _card(
                    const Center(
                      child: Text('No shared payments recorded yet.'),
                    ),
                  ),
                ..._repayments.map(
                  (repayment) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _repaymentCard(repayment),
                  ),
                ),
              ],
            ),
          );
    return widget.appLayoutBuilder?.call(body) ?? body;
  }
}

class _ParticipantFields {
  final name = TextEditingController();
  final amount = TextEditingController();
  void dispose() {
    name.dispose();
    amount.dispose();
  }
}

String _dateValue(DateTime date) =>
    date.toLocal().toIso8601String().substring(0, 16);
Map<String, dynamic>? _find(List<Map<String, dynamic>> rows, Object? id) =>
    rows.firstWhereOrNull((row) => row['_id']?.toString() == id?.toString());

extension _IterableFirst<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
  T? firstWhereOrNull(bool Function(T value) test) {
    for (final value in this) {
      if (test(value)) return value;
    }
    return null;
  }
}
