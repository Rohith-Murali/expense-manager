import 'account_service.dart';
import 'auth_service.dart';

abstract interface class CreditCardRepository {
  Future<CreditCardSummary> loadSummary(String accountId);

  Future<List<CreditCardPayment>> loadPayments(String accountId);

  Future<List<ManagedAccount>> loadAccounts();

  Future<void> recordPayment({
    required String cardId,
    required String sourceAccountId,
    required double amount,
    required String description,
    required List<Map<String, dynamic>> repaymentAllocations,
  });
}

class CreditCardService implements CreditCardRepository {
  CreditCardService._();

  static final instance = CreditCardService._();

  @override
  Future<CreditCardSummary> loadSummary(String accountId) async {
    final response = await AuthService.instance.getData(
      '/accounts/$accountId/credit-card/summary',
    );
    return CreditCardSummary.fromJson(
      _asMap(unwrapApiResponseData(response), 'Credit card summary'),
    );
  }

  @override
  Future<List<CreditCardPayment>> loadPayments(String accountId) async {
    final response = unwrapApiResponseData(
      await AuthService.instance.getData(
        '/accounts/$accountId/credit-card/payments',
      ),
    );
    if (response is! List) {
      throw const CreditCardDataException(
        'Credit card payments were returned in an unexpected format.',
      );
    }
    return response
        .map(
          (item) =>
              CreditCardPayment.fromJson(_asMap(item, 'Credit card payment')),
        )
        .toList();
  }

  @override
  Future<List<ManagedAccount>> loadAccounts() =>
      AccountService.instance.loadAccounts(includeArchived: false);

  @override
  Future<void> recordPayment({
    required String cardId,
    required String sourceAccountId,
    required double amount,
    required String description,
    required List<Map<String, dynamic>> repaymentAllocations,
  }) async {
    await AuthService.instance.postData(
      '/account/$sourceAccountId/transactions',
      {
        'type': 'transfer',
        'amount': amount,
        'toAccountId': cardId,
        'description': description,
        'repaymentAllocations': repaymentAllocations,
      },
    );
  }
}

class CreditCardSummary {
  const CreditCardSummary({
    required this.currency,
    required this.creditLimit,
    required this.statementClosingDay,
    required this.paymentDueDays,
    required this.outstandingBalance,
    required this.availableCredit,
    required this.reservedFunds,
    required this.statements,
    required this.reservedReceipts,
    this.upcomingObligation,
  });

  final String currency;
  final double creditLimit;
  final int statementClosingDay;
  final int paymentDueDays;
  final double outstandingBalance;
  final double availableCredit;
  final double reservedFunds;
  final List<CreditCardStatement> statements;
  final List<CreditCardReservedReceipt> reservedReceipts;
  final CreditCardObligation? upcomingObligation;

  factory CreditCardSummary.fromJson(Map<String, dynamic> json) {
    final account = _asMap(json['account'], 'Credit card account');
    final statements = _asMapList(
      json['statements'],
      'Credit card statements',
    ).map(CreditCardStatement.fromJson).toList();
    final reservedReceipts = _asMapList(
      json['reservedReceipts'],
      'Reserved repayments',
    ).map(CreditCardReservedReceipt.fromJson).toList();
    final upcoming = json['upcomingObligation'];

    return CreditCardSummary(
      currency: account['currency'] as String? ?? 'INR',
      creditLimit: _number(account['creditLimit'], 'Credit limit'),
      statementClosingDay: _integer(
        account['statementClosingDay'],
        'Statement closing day',
      ),
      paymentDueDays: _integer(account['paymentDueDays'], 'Payment due days'),
      outstandingBalance: _number(
        json['outstandingBalance'],
        'Outstanding balance',
      ),
      availableCredit: _number(json['availableCredit'], 'Available credit'),
      reservedFunds: _number(json['reservedFunds'], 'Reserved repayments'),
      statements: statements,
      reservedReceipts: reservedReceipts,
      upcomingObligation: upcoming == null
          ? null
          : CreditCardObligation.fromJson(
              _asMap(upcoming, 'Upcoming card obligation'),
            ),
    );
  }
}

class CreditCardStatement {
  const CreditCardStatement({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.dueDate,
    required this.statementBalance,
    required this.purchases,
  });

  final String id;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime dueDate;
  final double statementBalance;
  final double purchases;

  factory CreditCardStatement.fromJson(Map<String, dynamic> json) =>
      CreditCardStatement(
        id: _string(json['_id'] ?? json['id'], 'Statement id'),
        periodStart: _date(json['periodStart'], 'Statement start date'),
        periodEnd: _date(json['periodEnd'], 'Statement end date'),
        dueDate: _date(json['dueDate'], 'Statement due date'),
        statementBalance: _number(
          json['statementBalance'],
          'Statement balance',
        ),
        purchases: _number(json['purchases'], 'Statement purchases'),
      );
}

class CreditCardPayment {
  const CreditCardPayment({
    required this.id,
    required this.amount,
    required this.date,
    required this.description,
    this.sourceAccountName,
  });

  final String id;
  final double amount;
  final DateTime date;
  final String description;
  final String? sourceAccountName;

  factory CreditCardPayment.fromJson(Map<String, dynamic> json) =>
      CreditCardPayment(
        id: _string(json['_id'] ?? json['id'], 'Payment id'),
        amount: _number(json['amount'], 'Payment amount'),
        date: _date(json['date'], 'Payment date'),
        description: json['description'] as String? ?? '',
        sourceAccountName: json['sourceAccountName'] as String?,
      );
}

class CreditCardReservedReceipt {
  const CreditCardReservedReceipt({
    required this.id,
    required this.destinationAccountId,
    required this.reservedAmount,
    required this.date,
    this.participantName,
    this.destinationAccountName,
  });

  final String id;
  final String destinationAccountId;
  final double reservedAmount;
  final DateTime date;
  final String? participantName;
  final String? destinationAccountName;

  factory CreditCardReservedReceipt.fromJson(Map<String, dynamic> json) {
    final destination = json['destinationAccountId'];
    final destinationMap = destination is Map
        ? _asMap(destination, 'Repayment destination account')
        : null;

    return CreditCardReservedReceipt(
      id: _string(json['_id'] ?? json['id'], 'Repayment receipt id'),
      destinationAccountId: _string(
        destinationMap?['_id'] ?? destination,
        'Repayment destination account id',
      ),
      destinationAccountName: destinationMap?['name'] as String?,
      reservedAmount: _number(json['reservedAmount'], 'Reserved amount'),
      date: _date(json['date'], 'Repayment receipt date'),
      participantName: json['participantName'] as String?,
    );
  }
}

class CreditCardObligation {
  const CreditCardObligation({
    required this.amountDue,
    required this.dueDate,
    required this.statementBalance,
    required this.paymentsAfterClose,
  });

  final double amountDue;
  final DateTime dueDate;
  final double statementBalance;
  final double paymentsAfterClose;

  factory CreditCardObligation.fromJson(Map<String, dynamic> json) =>
      CreditCardObligation(
        amountDue: _number(json['amountDue'], 'Amount due'),
        dueDate: _date(json['dueDate'], 'Obligation due date'),
        statementBalance: _number(
          json['statementBalance'],
          'Obligation statement balance',
        ),
        paymentsAfterClose: _number(
          json['paymentsAfterClose'],
          'Payments after statement close',
        ),
      );
}

class CreditCardDataException implements Exception {
  const CreditCardDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

Map<String, dynamic> _asMap(Object? value, String label) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw CreditCardDataException(
    '$label were returned in an unexpected format.',
  );
}

List<Map<String, dynamic>> _asMapList(Object? value, String label) {
  if (value == null) return const [];
  if (value is! List) {
    throw CreditCardDataException(
      '$label were returned in an unexpected format.',
    );
  }
  return value.map((item) => _asMap(item, label)).toList();
}

double _number(Object? value, String label) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw CreditCardDataException(
    '$label were returned in an unexpected format.',
  );
}

int _integer(Object? value, String label) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw CreditCardDataException(
    '$label were returned in an unexpected format.',
  );
}

String _string(Object? value, String label) {
  if (value is String && value.isNotEmpty) return value;
  throw CreditCardDataException(
    '$label were returned in an unexpected format.',
  );
}

DateTime _date(Object? value, String label) {
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw CreditCardDataException(
    '$label were returned in an unexpected format.',
  );
}
