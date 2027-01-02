import 'auth_service.dart';

class ManagedSubcategory {
  const ManagedSubcategory({
    required this.id,
    required this.name,
    this.icon = 'coffee',
    this.color = '#00BFA6',
  });

  final String id;
  final String name;
  final String icon;
  final String color;

  factory ManagedSubcategory.fromJson(Map<String, dynamic> json) =>
      ManagedSubcategory(
        id: (json['_id'] ?? json['id']).toString(),
        name: json['name'] as String? ?? 'Unnamed subcategory',
        icon: json['icon'] as String? ?? 'coffee',
        color: json['color'] as String? ?? '#00BFA6',
      );
}

class ManagedCategory {
  const ManagedCategory({
    required this.id,
    required this.name,
    required this.type,
    this.icon = 'layers',
    this.color = '#00BFA6',
    this.subcategories = const [],
  });

  final String id;
  final String name;
  final String type;
  final String icon;
  final String color;
  final List<ManagedSubcategory> subcategories;

  factory ManagedCategory.fromJson(
    Map<String, dynamic> json, {
    List<ManagedSubcategory> subcategories = const [],
  }) => ManagedCategory(
    id: (json['_id'] ?? json['id']).toString(),
    name: json['name'] as String? ?? 'Unnamed category',
    type: json['type'] as String? ?? 'expense',
    icon: json['icon'] as String? ?? 'layers',
    color: json['color'] as String? ?? '#00BFA6',
    subcategories: subcategories,
  );
}

class CategoryService {
  CategoryService._();

  static final instance = CategoryService._();

  Future<List<ManagedCategory>> loadCategories(
    String accountId,
    String type,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/categories',
      queryParameters: {'type': type},
    );
    final raw = _list(response, 'Categories');
    final categories = raw.map(ManagedCategory.fromJson).toList();
    final hydrated = await Future.wait(
      categories.map((category) async {
        final subcategories = await loadSubcategories(accountId, category.id);
        return ManagedCategory(
          id: category.id,
          name: category.name,
          type: category.type,
          icon: category.icon,
          color: category.color,
          subcategories: subcategories,
        );
      }),
    );
    return hydrated;
  }

  Future<List<ManagedSubcategory>> loadSubcategories(
    String accountId,
    String categoryId,
  ) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/categories/$categoryId/subcategories',
    );
    return _list(
      response,
      'Subcategories',
    ).map(ManagedSubcategory.fromJson).toList();
  }

  Future<void> seedDefaults(String accountId) async {
    await AuthService.instance.postData(
      '/account/$accountId/categories/defaults',
      {},
    );
  }

  Future<Map<String, dynamic>> createCategory(
    String accountId,
    Map<String, dynamic> payload,
  ) async {
    return _map(
      await AuthService.instance.postData(
        '/account/$accountId/categories',
        payload,
      ),
      'Category',
    );
  }

  Future<void> updateCategory(
    String accountId,
    String categoryId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.putData(
      '/account/$accountId/categories/$categoryId',
      payload,
    );
  }

  Future<void> deleteCategory(String accountId, String categoryId) async {
    return deleteCategoryWithConfirmation(accountId, categoryId);
  }

  Future<void> deleteCategoryWithConfirmation(
    String accountId,
    String categoryId, {
    bool confirmTransactions = false,
  }) async {
    await AuthService.instance.deleteData(
      '/account/$accountId/categories/$categoryId'
      '${confirmTransactions ? '?confirmTransactions=true' : ''}',
    );
  }

  Future<void> createSubcategory(
    String accountId,
    String categoryId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.postData(
      '/account/$accountId/categories/$categoryId/subcategories',
      {...payload, 'parentCategoryId': categoryId},
    );
  }

  Future<void> deleteSubcategory(
    String accountId,
    String categoryId,
    String subcategoryId,
  ) async {
    return deleteSubcategoryWithConfirmation(
      accountId,
      categoryId,
      subcategoryId,
    );
  }

  Future<void> deleteSubcategoryWithConfirmation(
    String accountId,
    String categoryId,
    String subcategoryId, {
    bool confirmTransactions = false,
  }) async {
    await AuthService.instance.deleteData(
      '/account/$accountId/categories/$categoryId/subcategories/$subcategoryId'
      '${confirmTransactions ? '?confirmTransactions=true' : ''}',
    );
  }

  Future<void> updateSubcategory(
    String accountId,
    String categoryId,
    String subcategoryId,
    Map<String, dynamic> payload,
  ) async {
    await AuthService.instance.putData(
      '/account/$accountId/categories/$categoryId/subcategories/$subcategoryId',
      payload,
    );
  }

  List<Map<String, dynamic>> _list(Object? value, String label) {
    final data = value is Map && value['data'] is List ? value['data'] : value;
    if (data is! List) {
      throw FormatException('$label were returned in an unexpected format.');
    }
    return data.map((item) {
      if (item is Map<String, dynamic>) return item;
      if (item is Map) return Map<String, dynamic>.from(item);
      throw FormatException('$label contain an invalid item.');
    }).toList();
  }

  Map<String, dynamic> _map(Object? value, String label) {
    final data = value is Map && value['data'] is Map ? value['data'] : value;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw FormatException('$label was returned in an unexpected format.');
  }
}
