import 'auth_service.dart';

class RepaymentParticipant {
  const RepaymentParticipant({
    required this.id,
    required this.name,
    required this.amount,
    required this.pending,
  });

  final String id;
  final String name;
  final double amount;
  final double pending;

  factory RepaymentParticipant.fromJson(Map<String, dynamic> json) {
    return RepaymentParticipant(
      id: _id(json['_id'] ?? json['id']),
      name: json['name'] as String? ?? '',
      amount: _number(json['amount']),
      pending: _number(json['pending']),
    );
  }
}

class RepaymentReceipt {
  const RepaymentReceipt({
    required this.id,
    required this.amount,
    required this.date,
    this.notes = '',
    this.participantId,
  });

  final String id;
  final double amount;
  final DateTime? date;
  final String notes;
  final String? participantId;

  factory RepaymentReceipt.fromJson(Map<String, dynamic> json) {
    return RepaymentReceipt(
      id: _id(json['_id'] ?? json['id']),
      amount: _number(json['amount']),
      date: _date(json['date']),
      notes: json['notes'] as String? ?? '',
      participantId: _optionalId(json['participantId']),
    );
  }
}

class RepaymentRecord {
  const RepaymentRecord({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.personalShare,
    required this.totalRepaid,
    required this.totalPending,
    required this.date,
    required this.sourceAccountId,
    required this.categoryId,
    required this.subcategoryId,
    required this.paymentTypeId,
    required this.creditCardAccountId,
    required this.notes,
    required this.participants,
    required this.receipts,
  });

  final String id;
  final String title;
  final double totalAmount;
  final double personalShare;
  final double totalRepaid;
  final double totalPending;
  final DateTime? date;
  final String? sourceAccountId;
  final String? categoryId;
  final String? subcategoryId;
  final String? paymentTypeId;
  final String? creditCardAccountId;
  final String notes;
  final List<RepaymentParticipant> participants;
  final List<RepaymentReceipt> receipts;

  factory RepaymentRecord.fromJson(Map<String, dynamic> json) {
    return RepaymentRecord(
      id: _id(json['_id'] ?? json['id']),
      title: json['title'] as String? ?? '',
      totalAmount: _number(json['totalAmount'] ?? json['amount']),
      personalShare: _number(json['personalShare']),
      totalRepaid: _number(json['totalRepaid']),
      totalPending: _number(json['totalPending']),
      date: _date(json['date']),
      sourceAccountId: _optionalId(json['sourceAccountId']),
      categoryId: _optionalId(json['categoryId']),
      subcategoryId: _optionalId(json['subcategoryId']),
      paymentTypeId: _optionalId(json['paymentTypeId']),
      creditCardAccountId: _optionalId(json['creditCardAccountId']),
      notes: json['notes'] as String? ?? '',
      participants: _maps(json['participants'])
          .map(RepaymentParticipant.fromJson)
          .toList(),
      receipts: _maps(json['receipts']).map(RepaymentReceipt.fromJson).toList(),
    );
  }
}

class RepaymentService {
  RepaymentService._();

  static final instance = RepaymentService._();

  Future<List<RepaymentRecord>> loadRepayments() async {
    final response = await AuthService.instance.getData('/repayments');
    if (response is! List) {
      throw const FormatException(
        'Repayments were returned in an unexpected format.',
      );
    }
    return response
        .map((item) => RepaymentRecord.fromJson(_map(item)))
        .toList();
  }

  Future<void> createReceipt(
    String repaymentId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.postData(
      '/repayments/$repaymentId/receipts',
      payload,
    );
  }

  Future<void> reverseReceipt(String repaymentId, String receiptId) async {
    await AuthService.instance.deleteData(
      '/repayments/$repaymentId/receipts/$receiptId',
    );
  }

  Future<void> deleteRepayment(String repaymentId) async {
    await AuthService.instance.deleteData('/repayments/$repaymentId');
  }
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const FormatException('Repayment data has an unexpected format.');
}

List<Map<String, dynamic>> _maps(Object? value) {
  if (value is! List) return const [];
  return value.map(_map).toList();
}

String _id(Object? value) => _optionalId(value) ?? '';

String? _optionalId(Object? value) {
  if (value is String) return value;
  if (value is Map) return _optionalId(value['_id'] ?? value['id']);
  return null;
}

double _number(Object? value) => value is num ? value.toDouble() : 0;

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
