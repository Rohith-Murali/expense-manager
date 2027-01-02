import 'auth_service.dart';

abstract interface class TransactionDetailRepository {
  Future<Map<String, dynamic>> loadTransaction(
    String accountId,
    String transactionId,
  );

  Future<List<Map<String, dynamic>>> loadTransactions(
    String accountId, {
    int limit = 1000,
  });

  Future<List<Map<String, dynamic>>> loadCategories(
    String accountId,
    String type,
  );

  Future<List<Map<String, dynamic>>> loadSubcategories(
    String accountId,
    String categoryId,
  );

  Future<List<Map<String, dynamic>>> loadPaymentTypes(
    String accountId,
    String type,
  );

  Future<List<Map<String, dynamic>>> loadAccounts();

  Future<void> updateTransaction(
    String accountId,
    String transactionId,
    Map<String, dynamic> transaction,
  );

  Future<void> createTransaction(
    String accountId,
    Map<String, dynamic> transaction,
  );

  Future<void> deleteTransaction(String accountId, String transactionId);
}

class TransactionDetailService implements TransactionDetailRepository {
  TransactionDetailService._();

  static final instance = TransactionDetailService._();

  @override
  Future<Map<String, dynamic>> loadTransaction(
    String accountId,
    String transactionId,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/transactions/$transactionId',
    );
    return _map(response, 'Transaction details');
  }

  @override
  Future<List<Map<String, dynamic>>> loadTransactions(
    String accountId, {
    int limit = 1000,
  }) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/transactions',
      queryParameters: {'limit': '$limit'},
    );
    return _mapList(response, 'Transactions');
  }

  @override
  Future<List<Map<String, dynamic>>> loadCategories(
    String accountId,
    String type,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/categories',
      queryParameters: {'type': type},
    );
    return _mapList(response, 'Categories');
  }

  @override
  Future<List<Map<String, dynamic>>> loadSubcategories(
    String accountId,
    String categoryId,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/categories/$categoryId/subcategories',
    );
    return _mapList(response, 'Subcategories');
  }

  @override
  Future<List<Map<String, dynamic>>> loadPaymentTypes(
    String accountId,
    String type,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/payment-types',
      queryParameters: {'type': type},
    );
    return _mapList(response, 'Payment types');
  }

  @override
  Future<List<Map<String, dynamic>>> loadAccounts() async {
    final response = await AuthService.instance.getData(
      '/accounts',
      queryParameters: const {'includeArchived': 'false'},
    );
    return _mapList(response, 'Accounts');
  }

  @override
  Future<void> updateTransaction(
    String accountId,
    String transactionId,
    Map<String, dynamic> transaction,
  ) async {
    await AuthService.instance.putData(
      '/account/$accountId/transactions/$transactionId',
      transaction,
    );
  }

  @override
  Future<void> createTransaction(
    String accountId,
    Map<String, dynamic> transaction,
  ) async {
    await AuthService.instance.postData(
      '/account/$accountId/transactions',
      transaction,
    );
  }

  @override
  Future<void> deleteTransaction(String accountId, String transactionId) async {
    await AuthService.instance.deleteData(
      '/account/$accountId/transactions/$transactionId',
    );
  }

  Map<String, dynamic> _map(Object? value, String label) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw TransactionDetailDataException(
      '$label were returned in an unexpected format.',
    );
  }

  List<Map<String, dynamic>> _mapList(Object? value, String label) {
    if (value is! List) {
      throw TransactionDetailDataException(
        '$label were returned in an unexpected format.',
      );
    }
    return value.map((item) => _map(item, label)).toList();
  }
}

class TransactionDetailDataException implements Exception {
  const TransactionDetailDataException(this.message);

  final String message;

  @override
  String toString() => message;
}
