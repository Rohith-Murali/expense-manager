import '../core/icons/app_icons.dart';
import 'auth_service.dart';
import 'dashboard_service.dart';

class AnalyticsOverview {
  const AnalyticsOverview({
    required this.summary,
    required this.comparison,
    required this.categories,
    required this.paymentTypes,
    required this.trends,
    required this.insights,
  });

  final Map<String, double> summary;
  final Map<String, double> comparison;
  final List<AnalyticsCategory> categories;
  final List<AnalyticsPaymentType> paymentTypes;
  final List<AnalyticsTrend> trends;
  final List<AnalyticsInsight> insights;
}

class AnalyticsCategory {
  const AnalyticsCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.total,
    required this.previousTotal,
    required this.budget,
    required this.icon,
    required this.color,
    required this.subcategories,
  });
  final String id, name, type, icon, color;
  final double total, previousTotal;
  final double? budget;
  final List<AnalyticsSubcategory> subcategories;
  double get percentUsed =>
      budget == null || budget! <= 0 ? 0 : total / budget! * 100;
}

class AnalyticsSubcategory {
  const AnalyticsSubcategory({
    required this.name,
    required this.total,
    required this.budget,
  });
  final String name;
  final double total;
  final double? budget;
}

class AnalyticsPaymentType {
  const AnalyticsPaymentType({
    required this.name,
    required this.total,
    required this.color,
    required this.icon,
  });
  final String name, color, icon;
  final double total;
}

class AnalyticsTrend {
  const AnalyticsTrend({
    required this.date,
    required this.income,
    required this.expense,
    required this.savings,
  });
  final String date;
  final double income, expense, savings;
}

class AnalyticsInsight {
  const AnalyticsInsight({
    required this.title,
    required this.detail,
    required this.kind,
    this.categoryId,
  });
  final String title, detail, kind;
  final String? categoryId;
}

class AnalyticsService {
  AnalyticsService._();
  static final instance = AnalyticsService._();

  Future<AnalyticsOverview> loadOverview(
    DashboardAccount account,
    DateTime period,
    bool yearly,
  ) async {
    final start = yearly
        ? DateTime(period.year)
        : DateTime(period.year, period.month);
    final end = yearly
        ? DateTime(period.year + 1)
        : DateTime(period.year, period.month + 1);
    final response = await AuthService.instance.getData(
      '/account/${account.id}/transactions/analytics/overview',
      queryParameters: {
        'startDate': start.toUtc().toIso8601String(),
        'endDate': end.toUtc().toIso8601String(),
        'comparisonStartDate':
            (yearly
                    ? DateTime(period.year - 1)
                    : DateTime(period.year, period.month - 1))
                .toUtc()
                .toIso8601String(),
        'comparisonEndDate': start.toUtc().toIso8601String(),
        'periodType': yearly ? 'year' : 'month',
        if (!yearly) 'budgetMonth': '${period.month}',
        if (!yearly) 'budgetYear': '${period.year}',
      },
    );
    final raw = _map(response);
    final summary = _summaryNumbers(_map(raw['summary']));
    final comparison = _summaryNumbers(_map(raw['comparison']));
    final categories = _list(raw['categories'])
        .map(
          (item) => AnalyticsCategory(
            id: _string(item['categoryId']),
            name: _string(item['categoryName']),
            type: _string(item['categoryType']),
            total: _number(item['total']),
            previousTotal: _number(item['previousTotal']),
            budget: item['budgetAmount'] == null
                ? null
                : _number(item['budgetAmount']),
            icon: _string(
              item['categoryIcon'],
              fallback: AppIcons.defaultForCategory(
                _string(item['categoryName']),
                type: _string(item['categoryType']),
              ),
            ),
            color: _string(item['categoryColor'], fallback: '#14B8A6'),
            subcategories: _list(item['subcategories'])
                .map(
                  (sub) => AnalyticsSubcategory(
                    name: _string(sub['subcategoryName']),
                    total: _number(sub['total']),
                    budget: sub['budgetAmount'] == null
                        ? null
                        : _number(sub['budgetAmount']),
                  ),
                )
                .toList(),
          ),
        )
        .toList();
    final paymentTypes = _list(raw['paymentTypes'])
        .map(
          (item) => AnalyticsPaymentType(
            name: _string(item['paymentTypeName']),
            total: _number(item['total']),
            color: _string(item['paymentTypeColor'], fallback: '#14B8A6'),
            icon: _string(
              item['paymentTypeIcon'],
              fallback: AppIcons.defaultForPaymentType(
                _string(item['paymentTypeName']),
              ),
            ),
          ),
        )
        .toList();
    final trends = _list(raw['trends'])
        .where((item) => item['period'] == 'current')
        .map(
          (item) => AnalyticsTrend(
            date: _string(item['date']),
            income: _number(item['income']),
            expense: _number(item['expense']),
            savings: _number(item['savings']),
          ),
        )
        .toList();
    final insights = _list(raw['insights'])
        .map(
          (item) => AnalyticsInsight(
            title: _string(item['title']),
            detail: _string(item['detail']),
            kind: _string(item['kind'], fallback: 'info'),
            categoryId: item['categoryId'] is String
                ? item['categoryId'] as String
                : null,
          ),
        )
        .toList();
    return AnalyticsOverview(
      summary: summary,
      comparison: comparison,
      categories: categories,
      paymentTypes: paymentTypes,
      trends: trends,
      insights: insights,
    );
  }

  static Map<String, dynamic> _map(Object? value) => value is Map
      ? value.map((key, value) => MapEntry(key.toString(), value))
      : <String, dynamic>{};
  static List<Map<String, dynamic>> _list(Object? value) =>
      value is List ? value.map(_map).toList() : <Map<String, dynamic>>[];
  static String _string(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;
  static double _number(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  static Map<String, double> _summaryNumbers(Map<String, dynamic> value) {
    final result = <String, double>{};
    for (final entry in value.entries) {
      if (entry.value is Map) {
        final nested = _map(entry.value);
        for (final item in nested.entries) {
          result['${entry.key}.${item.key}'] = _number(item.value);
        }
      } else {
        result[entry.key] = _number(entry.value);
      }
    }
    return result;
  }
}
