import '../core/icons/app_icons.dart';
import 'auth_service.dart';

class ManagedAccount {
  const ManagedAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.openingBalance,
    required this.currency,
    required this.color,
    required this.description,
    required this.icon,
    this.isArchived = false,
    this.creditLimit,
    this.statementClosingDay,
    this.paymentDueDays,
  });

  final String id;
  final String name;
  final String type;
  final double balance;
  final double openingBalance;
  final String currency;
  final String color;
  final String description;
  final String icon;
  final bool isArchived;
  final double? creditLimit;
  final int? statementClosingDay;
  final int? paymentDueDays;

  factory ManagedAccount.fromJson(Map<String, dynamic> json) {
    final id = json['_id'] ?? json['id'];
    final name = json['name'];
    final type = json['type'];
    if (id is! String || name is! String || type is! String) {
      throw const FormatException('An account has incomplete details.');
    }
    final rawIcon = json['icon'];

    return ManagedAccount(
      id: id,
      name: name,
      type: type,
      balance: _number(json['currentBalance']),
      openingBalance: _number(json['openingBalance']),
      currency: json['currency'] as String? ?? 'INR',
      color: json['color'] as String? ?? '#14B8A6',
      description: json['description'] as String? ?? '',
      icon: rawIcon is String && rawIcon.trim().isNotEmpty
          ? rawIcon
          : AppIcons.defaultForAccountType(type),
      isArchived: json['isArchived'] as bool? ?? false,
      creditLimit: _optionalNumber(json['creditLimit']),
      statementClosingDay: _optionalInt(json['statementClosingDay']),
      paymentDueDays: _optionalInt(json['paymentDueDays']),
    );
  }

  static double _number(Object? value) {
    if (value is num) return value.toDouble();
    return 0;
  }

  static double? _optionalNumber(Object? value) =>
      value is num ? value.toDouble() : null;

  static int? _optionalInt(Object? value) =>
      value is num ? value.toInt() : null;
}

class AccountService {
  AccountService._();

  static final instance = AccountService._();

  Future<List<ManagedAccount>> loadAccounts({
    bool includeArchived = true,
  }) async {
    final response = unwrapApiResponseData(
      await AuthService.instance.getData(
        '/accounts',
        queryParameters: {'includeArchived': '$includeArchived'},
      ),
    );
    if (response is! List) {
      throw const FormatException(
        'Accounts were returned in an unexpected format.',
      );
    }
    return response.map((item) {
      if (item is Map<String, dynamic>) return ManagedAccount.fromJson(item);
      if (item is Map) {
        return ManagedAccount.fromJson(Map<String, dynamic>.from(item));
      }
      throw const FormatException('An account has an unexpected format.');
    }).toList();
  }

  Future<void> createAccount(Map<String, dynamic> account) async {
    await AuthService.instance.postData('/accounts', account);
  }

  Future<void> updateAccount(
    String accountId,
    Map<String, dynamic> account,
  ) async {
    await AuthService.instance.putData('/accounts/$accountId', account);
  }

  Future<void> deleteAccount(String accountId) async {
    await AuthService.instance.deleteData('/accounts/$accountId');
  }

  Future<void> toggleArchiveAccount(String accountId) async {
    await AuthService.instance.patchData('/accounts/$accountId/archive', {});
  }
}
