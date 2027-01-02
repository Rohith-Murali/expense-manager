import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icon.dart';
import '../services/account_service.dart';
import '../services/credit_card_service.dart';
import '../services/dashboard_service.dart';
import '../services/transaction_detail_service.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';
import '../widgets/compact_back_button.dart';
import '../widgets/transaction_card.dart';
import 'all_transactions_screen.dart';
import 'transaction_detail_screen.dart';

class CreditCardDetailsScreen extends StatefulWidget {
  const CreditCardDetailsScreen({
    required this.account,
    required this.onBack,
    this.onNavigate,
    this.repository,
    this.loadTransactions,
    this.transactionRepository,
    this.appLayoutBuilder,
    super.key,
  });

  final DashboardAccount account;
  final VoidCallback onBack;
  final ValueChanged<String>? onNavigate;
  final CreditCardRepository? repository;
  final Future<List<AccountTransaction>> Function(String accountId)?
  loadTransactions;
  final TransactionDetailRepository? transactionRepository;
  final Widget Function(Widget child)? appLayoutBuilder;

  @override
  State<CreditCardDetailsScreen> createState() =>
      _CreditCardDetailsScreenState();
}

class _CreditCardDetailsScreenState extends State<CreditCardDetailsScreen> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  CreditCardSummary? _summary;
  List<CreditCardPayment> _payments = [];
  List<AccountTransaction>? _transactions;
  List<ManagedAccount> _accounts = [];
  final Map<String, String> _allocationAmounts = {};
  final Map<String, TextEditingController> _allocationControllers = {};
  String? _selectedSourceAccountId;
  String? _cardError;
  String? _accountsError;
  String? _actionError;
  String? _transactionsError;
  String? _success;
  bool _loadingCardData = true;
  bool _loadingTransactions = true;
  bool _loadingAccounts = true;
  bool _saving = false;
  bool _showAllStatements = false;
  bool _showAllPayments = false;

  CreditCardRepository get _repository =>
      widget.repository ?? CreditCardService.instance;

  List<ManagedAccount> get _sourceAccounts => _accounts
      .where(
        (account) =>
            !account.isArchived &&
            (account.type == 'BANK' || account.type == 'CASH'),
      )
      .toList();

  List<CreditCardReservedReceipt> get _allocatableReceipts {
    final sourceId = _selectedSourceAccountId;
    if (sourceId == null || _summary == null) return const [];
    return _summary!.reservedReceipts
        .where((receipt) => receipt.destinationAccountId == sourceId)
        .toList();
  }

  double get _allocationTotal => _allocationAmounts.values.fold(
    0,
    (total, value) => total + (double.tryParse(value) ?? 0),
  );

  @override
  void initState() {
    super.initState();
    _loadCardData();
    _loadAccounts();
    _loadTransactions();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    for (final controller in _allocationControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCardData() async {
    setState(() {
      _loadingCardData = true;
      _cardError = null;
    });
    try {
      final results = await Future.wait<Object>([
        _repository.loadSummary(widget.account.id),
        _repository.loadPayments(widget.account.id),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as CreditCardSummary;
        _payments = results[1] as List<CreditCardPayment>;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _cardError = 'Unable to load credit card history. $error';
      });
    } finally {
      if (mounted) setState(() => _loadingCardData = false);
    }
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _loadingAccounts = true;
      _accountsError = null;
    });
    try {
      final accounts = await _repository.loadAccounts();
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        if (!_sourceAccounts.any(
          (account) => account.id == _selectedSourceAccountId,
        )) {
          _selectedSourceAccountId = _sourceAccounts.isEmpty
              ? null
              : _sourceAccounts.first.id;
        }
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _accountsError = 'Unable to load payment accounts. $error';
      });
    } finally {
      if (mounted) setState(() => _loadingAccounts = false);
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _loadingTransactions = true;
      _transactionsError = null;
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
        _loadingTransactions = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _transactionsError = error.toString();
        _loadingTransactions = false;
      });
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_loadCardData(), _loadAccounts(), _loadTransactions()]);
  }

  Future<void> _recordPayment() async {
    final amount = double.tryParse(_amountController.text.trim());
    final sourceId = _selectedSourceAccountId;
    if (sourceId == null || amount == null || !amount.isFinite || amount <= 0) {
      setState(
        () => _actionError =
            'Choose a bank or cash account and enter a valid payment amount.',
      );
      return;
    }

    final receiptAmounts = {
      for (final receipt in _allocatableReceipts)
        receipt.id: receipt.reservedAmount,
    };
    for (final allocation in _allocationAmounts.entries) {
      if (allocation.value.trim().isEmpty) continue;
      final allocationAmount = double.tryParse(allocation.value.trim());
      if (allocationAmount == null ||
          !allocationAmount.isFinite ||
          allocationAmount < 0) {
        setState(
          () => _actionError = 'Enter a valid repayment allocation amount.',
        );
        return;
      }
      if (allocationAmount > (receiptAmounts[allocation.key] ?? 0)) {
        setState(
          () => _actionError =
              'A repayment allocation exceeds its available amount.',
        );
        return;
      }
    }
    if (_allocationTotal > amount) {
      setState(
        () => _actionError =
            'Repayment allocations cannot exceed the payment amount.',
      );
      return;
    }

    final allocations = _allocationAmounts.entries
        .map(
          (entry) =>
              (receiptId: entry.key, amount: double.tryParse(entry.value) ?? 0),
        )
        .where((entry) => entry.amount > 0)
        .map((entry) => {'receiptId': entry.receiptId, 'amount': entry.amount})
        .toList();
    final description = _descriptionController.text.trim();

    setState(() {
      _saving = true;
      _actionError = null;
      _success = null;
    });
    try {
      await _repository.recordPayment(
        cardId: widget.account.id,
        sourceAccountId: sourceId,
        amount: amount,
        description: description.isEmpty
            ? 'Payment to ${widget.account.name}'
            : description,
        repaymentAllocations: allocations,
      );
      if (!mounted) return;
      _amountController.clear();
      _descriptionController.clear();
      _allocationAmounts.clear();
      for (final controller in _allocationControllers.values) {
        controller.clear();
      }
      setState(() => _success = 'Payment recorded.');
      await Future.wait([_loadCardData(), _loadTransactions()]);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _actionError = 'Unable to record card payment. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatMoney(num value, String currency) => NumberFormat.currency(
    locale: 'en_IN',
    name: currency,
    symbol: currency == 'INR' ? '₹' : '$currency ',
    decimalDigits: 2,
  ).format(value);

  String _formatDate(DateTime value) =>
      DateFormat('d MMM yyyy', 'en_IN').format(value.toUtc());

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
    if (updated == true && mounted) {
      await Future.wait([_loadCardData(), _loadTransactions()]);
    }
  }

  Future<void> _openAllTransactions() async {
    if (widget.onNavigate != null) {
      widget.onNavigate!('Transactions');
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AllTransactionsScreen(
          account: widget.account,
          onBack: () => Navigator.of(context).pop(),
          appLayoutBuilder: widget.appLayoutBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final errors = [
      _cardError,
      _accountsError,
      _actionError,
    ].whereType<String>().toList();
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        children: [
          _buildHeader(summary),
          if (errors.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildMessage(errors.join('\n'), isError: true),
          ],
          if (_success != null) ...[
            const SizedBox(height: 10),
            _buildMessage(_success!, isError: false),
          ],
          if (summary == null && _loadingCardData) ...[
            const SizedBox(height: 28),
            const Center(child: CircularProgressIndicator()),
          ] else if (summary == null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadCardData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ] else ...[
            const SizedBox(height: 12),
            _buildMetricRows(summary),
            const SizedBox(height: 12),
            _buildUpcomingObligation(summary),
            const SizedBox(height: 16),
            _buildStatementHistory(summary),
            const SizedBox(height: 12),
            _buildRecentPayments(summary.currency),
            const SizedBox(height: 12),
            _buildPaymentForm(summary.currency),
            const SizedBox(height: 18),
            _buildTransactionsSection(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(CreditCardSummary? summary) {
    final theme = Theme.of(context);
    final accountColor =
        parseHexColor(widget.account.color) ?? AppTheme.primaryFor(context);
    return Row(
      children: [
        CompactBackButton(
          onPressed: widget.onBack,
          tooltip: 'Back to accounts',
        ),
        const SizedBox(width: 8),
        AppIcon(
          iconKey: widget.account.icon,
          color: accountColor,
          size: 21,
          containerSize: 40,
          containerColor: accountColor.withValues(alpha: .14),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            widget.account.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimaryFor(context),
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryFor(context).withValues(alpha: .10),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppTheme.primaryFor(context).withValues(alpha: .24),
            ),
          ),
          child: Text(
            'CREDIT CARD',
            style: TextStyle(
              color: AppTheme.primaryFor(context),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Refresh credit card details',
          onPressed: _loadingCardData ? null : _refresh,
          visualDensity: VisualDensity.compact,
          icon: _loadingCardData
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildMetricRows(CreditCardSummary summary) {
    final metrics = [
      _CreditCardMetric(
        label: 'Outstanding',
        value: _formatMoney(summary.outstandingBalance, summary.currency),
        icon: Icons.credit_card_outlined,
        color: AppTheme.expenseFor(context),
        gradient: AppTheme.expenseGradientFor(context),
      ),
      _CreditCardMetric(
        label: 'Available credit',
        value: _formatMoney(summary.availableCredit, summary.currency),
        icon: Icons.account_balance_wallet_outlined,
        color: AppTheme.incomeFor(context),
        gradient: AppTheme.incomeGradientFor(context),
      ),
      _CreditCardMetric(
        label: 'Credit limit',
        value: _formatMoney(summary.creditLimit, summary.currency),
        icon: Icons.credit_card,
        color: AppTheme.transferFor(context),
        gradient: AppTheme.cyanGradientFor(context),
      ),
      _CreditCardMetric(
        label: 'Reserved repayments',
        value: _formatMoney(summary.reservedFunds, summary.currency),
        icon: Icons.handshake_outlined,
        color: AppTheme.repaymentFor(context),
        gradient: AppTheme.repaymentGradientFor(context),
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradientFor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.borderHighlightFor(context).withValues(alpha: .6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradientFor(context),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Card Summary',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Current credit position',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryFor(context),
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      'Closes day ${summary.statementClosingDay} · due in '
                      '${summary.paymentDueDays} days',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryFor(context),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: metrics[0]),
              const SizedBox(width: 6),
              Expanded(child: metrics[1]),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: metrics[2]),
              const SizedBox(width: 6),
              Expanded(child: metrics[3]),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Reserved repayments are earmarked for this card bill and are not '
            'spendable.',
            style: TextStyle(
              color: AppTheme.textSecondaryFor(context),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsSection() {
    final transactions = List<AccountTransaction>.of(_transactions ?? [])
      ..sort((left, right) {
        final leftDate = left.date;
        final rightDate = right.date;
        if (leftDate == null || rightDate == null) {
          if (leftDate == rightDate) return 0;
          return leftDate == null ? 1 : -1;
        }
        return rightDate.compareTo(leftDate);
      });
    final recentTransactions = transactions.take(5).toList();

    return Column(
      children: [
        _buildSectionHeading(
          icon: Icons.history,
          title: 'Recent transactions',
          actionLabel: 'Show all',
          onAction: _openAllTransactions,
        ),
        if (_loadingTransactions && _transactions == null)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_transactionsError != null && _transactions == null)
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _buildMessage(
                  'Could not load transactions. $_transactionsError',
                  isError: true,
                ),
              ),
              TextButton.icon(
                onPressed: _loadTransactions,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          )
        else if (recentTransactions.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _buildEmptyMessage(
              'No transactions recorded for this card.',
            ),
          )
        else
          ...recentTransactions.map(
            (transaction) => Padding(
              padding: const EdgeInsets.only(top: 5),
              child: TransactionCard(
                transaction: transaction,
                dense: true,
                onTap: () => _openTransaction(transaction),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUpcomingObligation(CreditCardSummary summary) {
    final obligation = summary.upcomingObligation;
    final accent = AppTheme.isDark(context)
        ? AppTheme.chartViolet
        : AppTheme.lightTransfer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.isDark(context)
            ? AppTheme.chartViolet.withValues(alpha: .08)
            : AppTheme.lightTransfer.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: AppTheme.isDark(context) ? .36 : .24),
        ),
      ),
      child: Row(
        children: [
          _iconBadge(Icons.calendar_month_outlined, accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming obligation',
                  style: TextStyle(
                    color: AppTheme.isDark(context)
                        ? AppTheme.chartViolet
                        : AppTheme.lightTransfer,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                if (obligation == null)
                  Text(
                    'No closed statement is currently due.',
                    style: TextStyle(
                      color: AppTheme.textSecondaryFor(context),
                      fontSize: 11,
                    ),
                  )
                else ...[
                  Text(
                    _formatMoney(obligation.amountDue, summary.currency),
                    style: TextStyle(
                      color: AppTheme.textPrimaryFor(context),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Due ${_formatDate(obligation.dueDate)} · Statement '
                    '${_formatMoney(obligation.statementBalance, summary.currency)} '
                    '− payments ${_formatMoney(obligation.paymentsAfterClose, summary.currency)}',
                    style: TextStyle(
                      color: AppTheme.textSecondaryFor(context),
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatementHistory(CreditCardSummary summary) {
    final statements = summary.statements;
    final visibleStatements = _showAllStatements
        ? statements
        : statements.take(3).toList();
    return Column(
      children: [
        _buildSectionHeading(
          icon: Icons.receipt_long_outlined,
          title: 'Statement History',
          actionLabel: _showAllStatements ? 'Show Less' : 'View All',
          onAction: () =>
              setState(() => _showAllStatements = !_showAllStatements),
        ),
        if (statements.isEmpty)
          _buildEmptyMessage('No closed statements yet.')
        else
          ...visibleStatements.map(
            (statement) => Padding(
              padding: const EdgeInsets.only(top: 5),
              child: _buildStatementTile(statement, summary.currency),
            ),
          ),
      ],
    );
  }

  Widget _buildStatementTile(CreditCardStatement statement, String currency) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: AppTheme.cardDecoration(
        context,
        radius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          _iconBadge(
            Icons.calendar_month_outlined,
            AppTheme.primaryFor(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_formatDate(statement.periodStart)} – '
                  '${_formatDate(statement.periodEnd)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textPrimaryFor(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Due ${_formatDate(statement.dueDate)}',
                  style: TextStyle(
                    color: AppTheme.textSecondaryFor(context),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatMoney(statement.statementBalance, currency),
                style: TextStyle(
                  color: AppTheme.textPrimaryFor(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Purchases ${_formatMoney(statement.purchases, currency)}',
                style: TextStyle(
                  color: AppTheme.textSecondaryFor(context),
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentPayments(String currency) {
    final visiblePayments = _showAllPayments
        ? _payments
        : _payments.take(3).toList();
    return Column(
      children: [
        _buildSectionHeading(
          icon: Icons.swap_horiz,
          title: 'Recent Payments',
          actionLabel: _showAllPayments ? 'Show Less' : 'View All',
          onAction: () => setState(() => _showAllPayments = !_showAllPayments),
        ),
        if (_payments.isEmpty)
          _buildEmptyMessage('No card payments recorded yet.')
        else
          ...visiblePayments.map(
            (payment) => _buildPaymentTile(payment, currency),
          ),
      ],
    );
  }

  Widget _buildPaymentTile(CreditCardPayment payment, String currency) {
    final color = AppTheme.incomeFor(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardFor(context).withValues(alpha: .72),
        border: Border(
          left: BorderSide(color: _borderColor(context)),
          right: BorderSide(color: _borderColor(context)),
          top: BorderSide(color: _borderColor(context)),
          bottom: BorderSide(color: _borderColor(context)),
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          _iconBadge(Icons.check, color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.description.isEmpty
                      ? 'Card payment'
                      : payment.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textPrimaryFor(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_formatDate(payment.date)}'
                  '${payment.sourceAccountName == null ? '' : ' · ${payment.sourceAccountName}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textSecondaryFor(context),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatMoney(payment.amount, currency),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentForm(String currency) {
    final sources = _sourceAccounts;
    final receipts = _allocatableReceipts;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: AppTheme.cardDecoration(
        context,
        radius: BorderRadius.circular(15),
        highlighted: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.credit_card_outlined,
                color: AppTheme.primaryFor(context),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Record a Payment',
                style: TextStyle(
                  color: AppTheme.textPrimaryFor(context),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_loadingAccounts)
            const LinearProgressIndicator()
          else if (sources.isEmpty)
            _buildEmptyMessage(
              'Add a cash or bank account to record a card payment.',
            )
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedSourceAccountId,
              isExpanded: true,
              decoration: _inputDecoration('Payment source account'),
              items: [
                for (final account in sources)
                  DropdownMenuItem(
                    value: account.id,
                    child: Text(account.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      _selectedSourceAccountId = value;
                      _allocationAmounts.clear();
                      for (final controller in _allocationControllers.values) {
                        controller.clear();
                      }
                    }),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _inputDecoration(
                      'Payment amount',
                      prefixIcon: Icons.currency_rupee,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: TextField(
                    controller: _descriptionController,
                    enabled: !_saving,
                    maxLength: 200,
                    decoration: _inputDecoration(
                      'Description (optional)',
                      prefixIcon: Icons.edit_outlined,
                    ).copyWith(counterText: ''),
                  ),
                ),
              ],
            ),
            if (receipts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Apply reserved repayments to this card payment',
                style: TextStyle(
                  color: AppTheme.textSecondaryFor(context),
                  fontSize: 11,
                ),
              ),
              for (final receipt in receipts)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _buildAllocationInput(receipt, currency),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Selected ${_formatMoney(_allocationTotal, currency)} of '
                  '${_formatMoney(double.tryParse(_amountController.text) ?? 0, currency)}',
                  style: TextStyle(
                    color: AppTheme.textSecondaryFor(context),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: FilledButton.icon(
              onPressed: _saving || _loadingAccounts || sources.isEmpty
                  ? null
                  : _recordPayment,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryFor(context),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.play_arrow, size: 20),
              label: Text(_saving ? 'Recording payment...' : 'Record Payment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationInput(
    CreditCardReservedReceipt receipt,
    String currency,
  ) {
    final controller = _allocationControllers.putIfAbsent(
      receipt.id,
      () => TextEditingController(text: _allocationAmounts[receipt.id] ?? ''),
    );
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.cardFor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${receipt.participantName ?? 'Repayment'} · received '
              '${_formatDate(receipt.date)} · available '
              '${_formatMoney(receipt.reservedAmount, currency)}'
              '${receipt.destinationAccountName == null ? '' : ' in ${receipt.destinationAccountName}'}',
              style: TextStyle(
                color: AppTheme.textSecondaryFor(context),
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 94,
            child: TextField(
              controller: controller,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration('Amount').copyWith(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
              ),
              onChanged: (value) =>
                  setState(() => _allocationAmounts[receipt.id] = value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading({
    required IconData icon,
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryFor(context), size: 18),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: AppTheme.textPrimaryFor(context),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: TextStyle(
                  color: AppTheme.primaryFor(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(Icons.chevron_right, size: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Text(
        message,
        style: TextStyle(color: AppTheme.textMutedFor(context), fontSize: 11),
      ),
    );
  }

  Widget _buildMessage(String message, {required bool isError}) {
    final color = isError
        ? AppTheme.errorFor(context)
        : AppTheme.incomeFor(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .30)),
      ),
      child: Text(message, style: TextStyle(color: color, fontSize: 12)),
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }

  InputDecoration _inputDecoration(String label, {IconData? prefixIcon}) {
    final theme = Theme.of(context);
    return InputDecoration(
      hintText: label,
      prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 17),
      isDense: true,
      filled: true,
      fillColor: AppTheme.cardFor(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
    );
  }

  Color _borderColor(BuildContext context) =>
      AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
}

class _CreditCardMetric extends StatelessWidget {
  const _CreditCardMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .38)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppTheme.textPrimaryFor(context),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
