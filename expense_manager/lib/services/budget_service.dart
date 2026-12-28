import 'auth_service.dart';
import 'dashboard_service.dart';

class BudgetSubcategory {
  const BudgetSubcategory({
    required this.id,
    required this.name,
    required this.amount,
    required this.spent,
    required this.budgetId,
    required this.icon,
    required this.color,
  });

  final String id;
  final String name;
  final double amount;
  final double spent;
  final String? budgetId;
  final String icon;
  final String color;
}

class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.amount,
    required this.spent,
    required this.budgetId,
    required this.subcategories,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final double amount;
  final double spent;
  final String? budgetId;
  final List<BudgetSubcategory> subcategories;

  double get categoryBudgetAmount => budgetId != null
      ? amount
      : subcategories.fold(
          0,
          (total, subcategory) => total + subcategory.amount,
        );
}

class BudgetPeriod {
  const BudgetPeriod({
    required this.month,
    required this.year,
    required this.count,
  });

  final int month;
  final int year;
  final int count;

  DateTime get date => DateTime(year, month);
}

class BudgetCategoryPeriod {
  const BudgetCategoryPeriod({
    required this.month,
    required this.year,
    required this.amount,
    required this.spent,
  });

  final int month;
  final int year;
  final double amount;
  final double spent;

  DateTime get date => DateTime(year, month);
}

class BudgetSnapshot {
  const BudgetSnapshot({required this.monthlyAmount, required this.categories});

  final double monthlyAmount;
  final List<BudgetCategory> categories;

  double get allocated => categories.fold(
    0,
    (total, category) => total + category.categoryBudgetAmount,
  );

  double get spent =>
      categories.fold(0, (total, category) => total + category.spent);
}

class BudgetService {
  BudgetService._();

  static final instance = BudgetService._();

  Future<BudgetSnapshot> loadSnapshot(
    DashboardAccount account,
    DateTime period,
  ) async {
    final month = period.month;
    final year = period.year;
    final start = DateTime(year, month).toUtc();
    final end = DateTime(
      year,
      month + 1,
    ).subtract(const Duration(milliseconds: 1)).toUtc();
    final accountPath = '/account/${account.id}';
    final responses = await Future.wait<Object?>([
      AuthService.instance.getData(
        '$accountPath/budgets/monthly',
        queryParameters: {'month': '$month', 'year': '$year'},
      ),
      AuthService.instance.getData(
        '$accountPath/budgets',
        queryParameters: {'month': '$month', 'year': '$year'},
      ),
      AuthService.instance.getData(
        '$accountPath/transactions/analytics/category-wise',
        queryParameters: {
          'type': 'expense',
          'startDate': start.toIso8601String(),
          'endDate': end.toIso8601String(),
          'budgetMonth': '$month',
          'budgetYear': '$year',
        },
      ),
      AuthService.instance.getData(
        '$accountPath/categories',
        queryParameters: const {'type': 'expense'},
      ),
    ]);

    final monthlyBudget = _map(responses[0], 'Monthly budget');
    final budgetCategories = _list(responses[1], 'Category budgets');
    final analytics = _map(responses[2], 'Budget spending');
    final rawCategories = _list(responses[3], 'Expense categories');
    final analyticsCategories = _list(
      analytics['categories'],
      'Budget categories',
    );
    final budgetsByCategory = <String, Map<String, dynamic>>{
      for (final row in budgetCategories)
        if (row['_id'] is String) row['_id'] as String: row,
    };
    final spendingByCategory = <String, Map<String, dynamic>>{};
    for (final item in analyticsCategories) {
      final categoryId = item['categoryId'];
      if (categoryId is String) spendingByCategory[categoryId] = item;
    }

    final subcategoryResponses = await Future.wait(
      rawCategories.map((category) {
        final categoryId = category['_id'];
        if (categoryId is! String) {
          throw const FormatException('A category has no identifier.');
        }
        return AuthService.instance.getData(
          '$accountPath/categories/$categoryId/subcategories',
        );
      }),
    );

    final categories = <BudgetCategory>[];
    for (var index = 0; index < rawCategories.length; index++) {
      final raw = rawCategories[index];
      final id = raw['_id'];
      if (id is! String) {
        throw const FormatException('A category has no identifier.');
      }
      final budgetCategory = budgetsByCategory[id] ?? const {};
      final spending = spendingByCategory[id] ?? const {};
      final rawBudgetSubcategories = budgetCategory['subcategories'];
      final budgetSubcategories = rawBudgetSubcategories is List
          ? rawBudgetSubcategories.map(
              (item) => _map(item, 'Budget subcategory'),
            )
          : const <Map<String, dynamic>>[];
      final budgetSubcategoriesById = <String, Map<String, dynamic>>{
        for (final subcategory in budgetSubcategories)
          if (subcategory['_id'] is String)
            subcategory['_id'] as String: subcategory,
      };
      final subcategories = _list(subcategoryResponses[index], 'Subcategories')
          .map((subcategory) {
            final subcategoryId = subcategory['_id'];
            if (subcategoryId is! String) {
              throw const FormatException('A subcategory has no identifier.');
            }
            final budget = budgetSubcategoriesById[subcategoryId] ?? const {};
            return BudgetSubcategory(
              id: subcategoryId,
              name: _string(subcategory['name'], 'Subcategory'),
              amount: _number(budget['amount']),
              spent: _findSubcategorySpend(
                spending['subcategories'],
                subcategoryId,
              ),
              budgetId: budget['budgetId'] is String
                  ? budget['budgetId'] as String
                  : null,
              icon: subcategory['icon'] is String
                  ? subcategory['icon'] as String
                  : 'other',
              color: subcategory['color'] is String
                  ? subcategory['color'] as String
                  : raw['color'] is String
                  ? raw['color'] as String
                  : '#64748b',
            );
          })
          .toList();

      categories.add(
        BudgetCategory(
          id: id,
          name: _string(raw['name'], 'Category'),
          icon: raw['icon'] is String ? raw['icon'] as String : 'other',
          color: raw['color'] is String ? raw['color'] as String : '#64748b',
          amount: _number(budgetCategory['amount']),
          spent: _number(spending['total']),
          budgetId: budgetCategory['budgetId'] is String
              ? budgetCategory['budgetId'] as String
              : null,
          subcategories: subcategories,
        ),
      );
    }

    return BudgetSnapshot(
      monthlyAmount: _number(monthlyBudget['amount']),
      categories: categories,
    );
  }

  Future<List<BudgetPeriod>> loadPeriods(String accountId) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/budgets/periods',
    );
    return _list(response, 'Budget periods').map((item) {
      final month = item['month'];
      final year = item['year'];
      final count = item['count'];
      if (month is! num || year is! num || count is! num) {
        throw const FormatException('A budget period is invalid.');
      }
      return BudgetPeriod(
        month: month.toInt(),
        year: year.toInt(),
        count: count.toInt(),
      );
    }).toList();
  }

  Future<List<BudgetCategoryPeriod>> loadCategoryHistory({
    required String accountId,
    required String categoryId,
  }) async {
    final periods = await loadPeriods(accountId);
    final accountPath = '/account/$accountId';
    final entries = await Future.wait(
      periods.map((period) async {
        final start = period.date.toUtc();
        final end = DateTime(
          period.year,
          period.month + 1,
        ).subtract(const Duration(milliseconds: 1)).toUtc();
        final responses = await Future.wait<Object?>([
          AuthService.instance.getData(
            '$accountPath/budgets',
            queryParameters: {
              'month': '${period.month}',
              'year': '${period.year}',
            },
          ),
          AuthService.instance.getData(
            '$accountPath/transactions/analytics/category-wise',
            queryParameters: {
              'type': 'expense',
              'startDate': start.toIso8601String(),
              'endDate': end.toIso8601String(),
              'budgetMonth': '${period.month}',
              'budgetYear': '${period.year}',
            },
          ),
        ]);
        final budgets = _list(responses[0], 'Category budgets');
        Map<String, dynamic>? categoryBudget;
        for (final budget in budgets) {
          if (budget['_id'] == categoryId) {
            categoryBudget = budget;
            break;
          }
        }
        if (categoryBudget == null) return null;

        final rawSubcategories = categoryBudget['subcategories'];
        final subcategories = rawSubcategories is List
            ? rawSubcategories.map((item) => _map(item, 'Budget subcategory'))
            : const <Map<String, dynamic>>[];
        final hasCategoryBudget = categoryBudget['budgetId'] is String;
        final hasSubcategoryBudgets = subcategories.any(
          (item) => item['budgetId'] is String,
        );
        if (!hasCategoryBudget && !hasSubcategoryBudgets) return null;
        final amount = hasCategoryBudget
            ? _number(categoryBudget['amount'])
            : subcategories.fold<double>(
                0,
                (total, item) => item['budgetId'] is String
                    ? total + _number(item['amount'])
                    : total,
              );

        final analytics = _map(responses[1], 'Budget spending');
        final categories = _list(analytics['categories'], 'Budget categories');
        final categorySpending = categories.where(
          (item) => item['categoryId'] == categoryId,
        );
        final spent = categorySpending.isEmpty
            ? 0.0
            : _number(categorySpending.first['total']);
        return BudgetCategoryPeriod(
          month: period.month,
          year: period.year,
          amount: amount,
          spent: spent,
        );
      }),
    );
    return entries.whereType<BudgetCategoryPeriod>().toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<List<AccountTransaction>> loadTransactions(
    DashboardAccount account,
    DateTime period,
  ) async {
    final start = DateTime(period.year, period.month);
    final end = DateTime(
      period.year,
      period.month + 1,
    ).subtract(const Duration(milliseconds: 1));
    final transactions = await DashboardService.instance
        .loadAccountTransactions(
          account.id,
          startDate: start,
          endDate: end,
          limit: 1000,
        );
    return transactions
        .where((transaction) => transaction.type == 'expense')
        .toList();
  }

  Future<void> saveMonthlyBudget(
    String accountId,
    DateTime period,
    double amount,
  ) async {
    await AuthService.instance.putData('/account/$accountId/budgets/monthly', {
      'month': period.month,
      'year': period.year,
      'amount': amount,
    });
  }

  Future<void> saveCategoryBudget({
    required String accountId,
    required String categoryId,
    required DateTime period,
    required double amount,
    String? budgetId,
  }) async {
    final path = '/account/$accountId/budgets';
    final body = {
      'category': categoryId,
      'month': period.month,
      'year': period.year,
      'amount': amount,
    };
    if (budgetId == null) {
      await AuthService.instance.postData(path, body);
    } else {
      await AuthService.instance.putData('$path/$budgetId', {'amount': amount});
    }
  }

  Future<void> saveSubcategoryBudget({
    required String accountId,
    required String categoryId,
    required String subcategoryId,
    required DateTime period,
    required double amount,
    String? budgetId,
  }) async {
    final path = '/account/$accountId/budgets';
    final body = {
      'category': categoryId,
      'subcategory': subcategoryId,
      'month': period.month,
      'year': period.year,
      'amount': amount,
    };
    if (budgetId == null) {
      await AuthService.instance.postData(path, body);
    } else {
      await AuthService.instance.putData('$path/$budgetId', {'amount': amount});
    }
  }

  Future<void> deleteBudget(String accountId, String budgetId) async {
    await AuthService.instance.deleteData(
      '/account/$accountId/budgets/$budgetId',
    );
  }

  Future<void> deleteCategoryBudget(
    String accountId,
    BudgetCategory category,
  ) async {
    final categoryBudgetId = category.budgetId;
    if (categoryBudgetId == null) {
      throw const FormatException('The category has no budget to delete.');
    }

    for (final subcategory in category.subcategories) {
      final budgetId = subcategory.budgetId;
      if (budgetId != null) {
        await deleteBudget(accountId, budgetId);
      }
    }
    await deleteBudget(accountId, categoryBudgetId);
  }

  Future<Map<String, dynamic>> copyBudget({
    required String accountId,
    required BudgetPeriod source,
    required DateTime target,
    bool overwrite = false,
  }) async {
    final response = await AuthService.instance.postData(
      '/account/$accountId/budgets/copy',
      {
        'sourceMonth': source.month,
        'sourceYear': source.year,
        'targetMonth': target.month,
        'targetYear': target.year,
        'overwrite': overwrite,
      },
    );
    return _map(response, 'Copied budgets');
  }

  static double _findSubcategorySpend(Object? value, String id) {
    if (value is! List) return 0;
    for (final item in value) {
      final row = _map(item, 'Subcategory spending');
      if (row['subcategoryId'] == id) return _number(row['total']);
    }
    return 0;
  }

  static List<Map<String, dynamic>> _list(Object? value, String label) {
    if (value is! List) {
      throw FormatException(
        '$label data was returned in an unexpected format.',
      );
    }
    return value.map((item) => _map(item, label)).toList();
  }

  static Map<String, dynamic> _map(Object? value, String label) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException('$label data was returned in an unexpected format.');
  }

  static String _string(Object? value, String label) {
    if (value is String) return value;
    throw FormatException('$label has no name.');
  }

  static double _number(Object? value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    throw const FormatException('A budget amount was invalid.');
  }
}
