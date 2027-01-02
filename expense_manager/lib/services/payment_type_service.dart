import 'auth_service.dart';

class ManagedPaymentType {
  const ManagedPaymentType({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    this.color = '#00BFA6',
    this.description = '',
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String type;
  final String icon;
  final String color;
  final String description;
  final bool isDefault;

  factory ManagedPaymentType.fromJson(Map<String, dynamic> json) =>
      ManagedPaymentType(
        id: (json['_id'] ?? json['id']).toString(),
        name: json['name'] as String? ?? 'Unnamed payment type',
        type: json['type'] as String? ?? 'expense',
        icon: json['icon'] as String? ?? 'other',
        color: json['color'] as String? ?? '#00BFA6',
        description: json['description'] as String? ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
      );
}

class PaymentTypeService {
  PaymentTypeService._();

  static final instance = PaymentTypeService._();

  Future<List<ManagedPaymentType>> loadPaymentTypes(
    String accountId, {
    String? type,
  }) async {
    final response = type == null
        ? await AuthService.instance.getData(
            '/account/$accountId/payment-types',
          )
        : await AuthService.instance.getData(
            '/account/$accountId/payment-types',
            queryParameters: {'type': type},
          );
    final data = response is List
        ? response
        : response is Map && response['data'] is List
        ? response['data'] as List
        : const [];
    return data.map((item) {
      if (item is Map<String, dynamic>) {
        return ManagedPaymentType.fromJson(item);
      }
      return ManagedPaymentType.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> seedDefaults(String accountId) async {
    await AuthService.instance.postData(
      '/account/$accountId/payment-types/defaults',
      {},
    );
  }

  Future<void> createPaymentType(
    String accountId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.postData(
      '/account/$accountId/payment-types',
      payload,
    );
  }

  Future<void> updatePaymentType(
    String accountId,
    String paymentTypeId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.putData(
      '/account/$accountId/payment-types/$paymentTypeId',
      payload,
    );
  }

  Future<void> deletePaymentType(String accountId, String paymentTypeId) async {
    await AuthService.instance.deleteData(
      '/account/$accountId/payment-types/$paymentTypeId',
    );
  }
}
