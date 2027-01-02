import 'package:intl/intl.dart';

import '../core/icons/app_icons.dart';
import '../models/account_type.dart';
import 'auth_service.dart';

class DashboardDataException implements Exception {
  const DashboardDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DashboardAccount {
  const DashboardAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.icon = 'wallet',
    this.color = '#14B8A6',
    this.openingBalance = 0,
    this.monthlyIncome = 0,
    this.monthlyExpenses = 0,
    this.monthlyBudget = 0,
  });

  final String id;
  final String name;
  final String type;
  final double balance;
  final String icon;
  final String color;
  final double openingBalance;
  final double monthlyIncome;
  final double monthlyExpenses;
  final double monthlyBudget;
}

class AccountTransaction {
  const AccountTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.description,
    required this.balanceAfter,
    this.category,
    this.categoryId,
    this.categoryIcon,
    this.categoryColor,
    this.subcategory,
    this.subcategoryId,
    this.subcategoryIcon,
    this.creditCardAccountId,
    this.isCreditCardPurchaseMirror = false,
    this.paymentType,
    this.paymentTypeIcon,
    this.paymentTypeColor,
  });

  final String id;
  final String type;
  final double amount;
  final DateTime? date;
  final String description;
  final double balanceAfter;
  final String? category;
  final String? categoryId;
  final String? categoryIcon;
  final String? categoryColor;
  final String? subcategory;
  final String? subcategoryId;
  final String? subcategoryIcon;
  final String? creditCardAccountId;
  final bool isCreditCardPurchaseMirror;
  final String? paymentType;
  final String? paymentTypeIcon;
  final String? paymentTypeColor;
}

class AccountTransactionSummary {
  const AccountTransactionSummary({
    required this.income,
    required this.expenses,
    this.transferIn = 0,
    this.transferOut = 0,
    this.repaymentsReceived = 0,
    this.creditCardExpenses = 0,
  });

  final double income;
  final double expenses;
  final double transferIn;
  final double transferOut;
  final double repaymentsReceived;
  final double creditCardExpenses;

  double get transfers => transferIn + transferOut;
}

class CreditCardCycleExpense {
  const CreditCardCycleExpense({
    required this.accountId,
    required this.name,
    required this.cycleStartDate,
    required this.cycleEndDate,
    required this.amount,
  });

  final String accountId;
  final String name;
  final DateTime cycleStartDate;
  final DateTime cycleEndDate;
  final double amount;
}

class CreditCardCycleSpending {
  const CreditCardCycleSpending({
    required this.expenses,
    required this.warnings,
  });

  final List<CreditCardCycleExpense> expenses;
  final List<String> warnings;
}

class DashboardObligation {
  const DashboardObligation({
    required this.title,
    required this.subtitle,
    required this.amount,
    this.dueDate,
    this.isEstimated = false,
  });

  final String title;
  final String subtitle;
  final double amount;
  final DateTime? dueDate;
  final bool isEstimated;
}

class SavingsBucketSummary {
  const SavingsBucketSummary({required this.name, required this.balance});

  final String name;
  final double balance;
}

class SavingsGoalSummary {
  const SavingsGoalSummary({
    required this.name,
    required this.currentAmount,
    required this.targetAmount,
    required this.progressPercent,
  });

  final String name;
  final double currentAmount;
  final double targetAmount;
  final double progressPercent;
}

class DashboardOverview {
  const DashboardOverview({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpenses,
    required this.monthlyBudget,
    required this.accounts,
    required this.obligations,
    required this.totalSaved,
    required this.bucketCount,
    required this.goalCount,
    required this.completedGoals,
    required this.buckets,
    required this.goals,
    required this.warnings,
  });

  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpenses;
  final double monthlyBudget;
  final List<DashboardAccount> accounts;
  final List<DashboardObligation> obligations;
  final double totalSaved;
  final int bucketCount;
  final int goalCount;
  final int completedGoals;
  final List<SavingsBucketSummary> buckets;
  final List<SavingsGoalSummary> goals;
  final List<String> warnings;
}

class DashboardService {
  DashboardService._();

  static final instance = DashboardService._();

  Future<List<AccountTransaction>> loadAccountTransactions(
    String accountId, {
    DateTime? startDate,
    DateTime? endDate,
    int limit = 1000,
  }) async {
    final queryParameters = <String, String>{
      'limit': '$limit',
      'includeBalanceAfter': 'true',
    };
    if (startDate != null) {
      queryParameters['startDate'] = startDate.toUtc().toIso8601String();
    }
    if (endDate != null) {
      queryParameters['endDate'] = endDate.toUtc().toIso8601String();
    }

    final response = await AuthService.instance.getData(
      '/account/$accountId/transactions',
      queryParameters: queryParameters,
    );
    if (response is! List) {
      throw const DashboardDataException(
        'Account transactions were returned in an unexpected format.',
      );
    }

    return response.map((item) {
      final transaction = _map(item, 'Account transactions');
      final id = transaction['_id'];
      final type = transaction['type'];
      if (id is! String || type is! String) {
        throw const DashboardDataException(
          'A transaction has incomplete details.',
        );
      }

      final rawCategory = transaction['categoryId'];
      final rawSubcategory = transaction['subcategoryId'];
      final rawPaymentType = transaction['paymentTypeId'];
      final rawCreditCardAccount = transaction['creditCardAccountId'];
      final creditCardAccount = rawCreditCardAccount is Map
          ? _map(rawCreditCardAccount, 'Transaction credit card account')
          : null;
      final creditCardAccountId = creditCardAccount?['_id'] is String
          ? creditCardAccount!['_id'] as String
          : rawCreditCardAccount is String
          ? rawCreditCardAccount
          : null;
      final hasCreditCardAccount = creditCardAccountId != null;
      final category = rawCategory is Map
          ? _map(rawCategory, 'Transaction category')
          : null;
      final subcategory = rawSubcategory is Map
          ? _map(rawSubcategory, 'Transaction subcategory')
          : null;
      final paymentType = rawPaymentType is Map
          ? _map(rawPaymentType, 'Transaction payment type')
          : null;
      final balanceAfter = transaction['balanceAfter'];
      if (balanceAfter is! num) {
        throw const DashboardDataException(
          'A transaction is missing its historical balance.',
        );
      }

      return AccountTransaction(
        id: id,
        type: type,
        amount: _number(transaction['amount']).abs(),
        date: _date(transaction['date']),
        description: transaction['description'] is String
            ? transaction['description'] as String
            : '',
        balanceAfter: balanceAfter.toDouble(),
        category: category?['name'] is String
            ? category!['name'] as String
            : null,
        categoryId: category?['_id'] is String
            ? category!['_id'] as String
            : null,
        categoryIcon: category?['icon'] is String
            ? category!['icon'] as String
            : null,
        categoryColor: category?['color'] is String
            ? category!['color'] as String
            : null,
        subcategory: subcategory?['name'] is String
            ? subcategory!['name'] as String
            : null,
        subcategoryId: subcategory?['_id'] is String
            ? subcategory!['_id'] as String
            : null,
        subcategoryIcon: subcategory?['icon'] is String
            ? subcategory!['icon'] as String
            : null,
        creditCardAccountId: creditCardAccountId,
        isCreditCardPurchaseMirror:
            transaction['isCreditCardPurchaseMirror'] == true,
        paymentType: paymentType?['name'] is String
            ? paymentType!['name'] as String
            : hasCreditCardAccount
            ? 'Credit Card'
            : type == 'transfer-in' || type == 'transfer-out'
            ? 'Bank Transfer'
            : null,
        paymentTypeIcon: paymentType?['icon'] is String
            ? paymentType!['icon'] as String
            : hasCreditCardAccount
            ? 'card'
            : type == 'transfer-in' || type == 'transfer-out'
            ? 'bank'
            : null,
        paymentTypeColor: paymentType?['color'] is String
            ? paymentType!['color'] as String
            : null,
      );
    }).toList();
  }

  Future<AccountTransactionSummary> loadAccountTransactionSummary(
    String accountId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await AuthService.instance.getData(
      '/account/$accountId/transactions/stats',
      queryParameters: {
        'startDate': startDate.toUtc().toIso8601String(),
        'endDate': endDate.toUtc().toIso8601String(),
      },
    );
    final stats = _map(response, 'Account transaction summary');
    final income = _map(stats['income'], 'Account income summary');
    final expenses = _map(stats['expense'], 'Account expense summary');
    return AccountTransactionSummary(
      income: _number(income['total']),
      expenses: _number(expenses['total']),
      transferIn: _number(
        _map(stats['transferIn'], 'Transfer-in summary')['total'],
      ),
      transferOut: _number(
        _map(stats['transferOut'], 'Transfer-out summary')['total'],
      ),
      repaymentsReceived: _number(stats['repaymentReceived']),
      creditCardExpenses: _number(stats['creditCardExpenses']),
    );
  }

  Future<CreditCardCycleSpending> loadCreditCardCycleSpending({
    required String accountId,
    DateTime? referenceDate,
  }) async {
    final rawAccounts = await AuthService.instance.getData(
      '/accounts',
      queryParameters: const {'includeArchived': 'false'},
    );
    final accounts = _mapList(rawAccounts, 'Accounts');
    final cycleAccounts =
        <({String id, String name, DateTime start, DateTime end})>[];
    final reference = (referenceDate ?? DateTime.now()).toUtc();
    final now = DateTime.utc(reference.year, reference.month, reference.day);

    for (final account in accounts.where(
      (item) => item['type'] == 'CREDIT_CARD',
    )) {
      final id = account['_id'];
      final name = account['name'];
      if (id is! String || name is! String) {
        throw const DashboardDataException(
          'A credit card account has incomplete details.',
        );
      }
      final closingDay = _integer(account['statementClosingDay']);
      if (closingDay <= 0) continue;
      final cycle = _currentCreditCardCycle(now, closingDay);
      cycleAccounts.add((
        id: id,
        name: name,
        start: cycle.start,
        end: cycle.end,
      ));
    }

    if (cycleAccounts.isEmpty) {
      return const CreditCardCycleSpending(expenses: [], warnings: []);
    }

    final transactions = await loadAccountTransactions(
      accountId,
      startDate: cycleAccounts
          .map((card) => card.start)
          .reduce((a, b) => a.isBefore(b) ? a : b),
      endDate: cycleAccounts
          .map((card) => card.end)
          .reduce((a, b) => a.isAfter(b) ? a : b),
      limit: 1000,
    );

    return CreditCardCycleSpending(
      expenses: [
        for (final card in cycleAccounts)
          CreditCardCycleExpense(
            accountId: card.id,
            name: card.name,
            cycleStartDate: card.start,
            cycleEndDate: card.end,
            amount: transactions
                .where(
                  (transaction) =>
                      transaction.type == 'expense' &&
                      !transaction.isCreditCardPurchaseMirror &&
                      transaction.creditCardAccountId == card.id &&
                      transaction.date != null &&
                      !transaction.date!.isBefore(card.start) &&
                      !transaction.date!.isAfter(card.end),
                )
                .fold<double>(
                  0,
                  (total, transaction) => total + transaction.amount,
                ),
          ),
      ],
      warnings: const [],
    );
  }

  Future<DashboardOverview> loadOverview() async {
    final warnings = <String>[];
    final rawAccounts = await AuthService.instance.getData(
      '/accounts',
      queryParameters: const {'includeArchived': 'false'},
    );
    final accounts = _mapList(rawAccounts, 'Accounts').map((account) {
      final id = account['_id'];
      final name = account['name'];
      final type = account['type'];
      if (id is! String || name is! String || type is! String) {
        throw const DashboardDataException(
          'An account has incomplete details.',
        );
      }
      final rawIcon = account['icon'];
      return DashboardAccount(
        id: id,
        name: name,
        type: type,
        balance: _number(account['currentBalance']),
        icon: rawIcon is String && rawIcon.trim().isNotEmpty
            ? rawIcon
            : AppIcons.defaultForAccountType(type),
        color: account['color'] is String
            ? account['color'] as String
            : '#14B8A6',
        openingBalance: _number(account['openingBalance']),
      );
    }).toList();

    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(
      now.year,
      now.month + 1,
    ).subtract(const Duration(milliseconds: 1));
    final accountResults = await Future.wait(
      accounts
          .where((account) => account.type != 'INVESTMENTS')
          .map(
            (account) => _loadAccountSummary(
              account,
              monthStart,
              monthEnd,
              now,
              warnings,
            ),
          ),
    );
    final accountSummaries = {
      for (final summary in accountResults) summary.accountId: summary,
    };
    final enrichedAccounts = accounts
        .map(
          (account) => DashboardAccount(
            id: account.id,
            name: account.name,
            type: account.type,
            balance: account.balance,
            icon: account.icon,
            color: account.color,
            openingBalance: account.openingBalance,
            monthlyIncome: accountSummaries[account.id]?.income ?? 0,
            monthlyExpenses: accountSummaries[account.id]?.expense ?? 0,
            monthlyBudget: accountSummaries[account.id]?.budget ?? 0,
          ),
        )
        .toList();

    final savingsResults = await Future.wait<Object?>([
      _optionalGet(
        '/savings/summary',
        'Savings totals could not be loaded.',
        warnings,
      ),
      _optionalGet(
        '/savings/buckets',
        'Savings buckets could not be loaded.',
        warnings,
        queryParameters: const {'status': 'active'},
      ),
      _optionalGet(
        '/savings/goals',
        'Savings goals could not be loaded.',
        warnings,
        queryParameters: const {'status': 'active'},
      ),
    ]);

    final savingsSummary = _optionalMap(savingsResults[0], 'Savings summary');
    final buckets = _optionalMapList(savingsResults[1], 'Savings buckets')
        .take(3)
        .map(
          (bucket) => SavingsBucketSummary(
            name: _requiredString(
              bucket['name'],
              'A savings bucket has no name.',
            ),
            balance: _number(bucket['balance']),
          ),
        )
        .toList();
    final goals = _optionalMapList(savingsResults[2], 'Savings goals')
        .take(3)
        .map((goal) {
          final currentAmount = _number(goal['currentAmount']);
          final targetAmount = _number(goal['targetAmount']);
          final progress = goal['progressPercent'] == null
              ? (targetAmount > 0 ? currentAmount / targetAmount * 100 : 0)
              : _number(goal['progressPercent']);
          return SavingsGoalSummary(
            name: _requiredString(goal['name'], 'A savings goal has no name.'),
            currentAmount: currentAmount,
            targetAmount: targetAmount,
            progressPercent: progress.clamp(0, 100).toDouble(),
          );
        })
        .toList();

    final obligations =
        accountResults.expand((result) => result.obligations).toList()
          ..sort((left, right) {
            if (left.dueDate == null) return right.dueDate == null ? 0 : 1;
            if (right.dueDate == null) return -1;
            return left.dueDate!.compareTo(right.dueDate!);
          });

    return DashboardOverview(
      totalBalance: enrichedAccounts.fold(
        0,
        (total, account) =>
            total +
            (AccountType.contributesToCombinedBalance(account.type)
                ? account.balance
                : 0),
      ),
      monthlyIncome: accountResults.fold(
        0,
        (total, result) => total + result.income,
      ),
      monthlyExpenses: accountResults.fold(
        0,
        (total, result) => total + result.expense,
      ),
      monthlyBudget: accountResults.fold(
        0,
        (total, result) => total + result.budget,
      ),
      accounts: enrichedAccounts,
      obligations: obligations.take(7).toList(),
      totalSaved: _number(savingsSummary?['totalSaved']),
      bucketCount: _integer(savingsSummary?['bucketCount']),
      goalCount: _integer(savingsSummary?['goalCount']),
      completedGoals: _integer(savingsSummary?['completedGoals']),
      buckets: buckets,
      goals: goals,
      warnings: warnings.toSet().toList(),
    );
  }

  Future<_AccountSummary> _loadAccountSummary(
    DashboardAccount account,
    DateTime monthStart,
    DateTime monthEnd,
    DateTime now,
    List<String> warnings,
  ) async {
    final accountPath = '/account/${account.id}';
    final requests = <Future<Object?>>[
      _optionalGet(
        '$accountPath/transactions/stats',
        'Monthly totals unavailable for ${account.name}.',
        warnings,
        queryParameters: {
          'startDate': monthStart.toUtc().toIso8601String(),
          'endDate': monthEnd.toUtc().toIso8601String(),
        },
      ),
      _optionalGet(
        '$accountPath/budgets/monthly',
        'Budget unavailable for ${account.name}.',
        warnings,
        queryParameters: {'month': '${now.month}', 'year': '${now.year}'},
      ),
      _optionalGet(
        '$accountPath/transactions',
        'Recurring items unavailable for ${account.name}.',
        warnings,
        queryParameters: const {'isRecurring': 'true', 'limit': '3'},
      ),
    ];
    if (account.type == 'CREDIT_CARD') {
      requests.add(
        _optionalGet(
          '/accounts/${account.id}/credit-card/summary',
          'Card due details unavailable for ${account.name}.',
          warnings,
        ),
      );
    }

    final results = await Future.wait<Object?>(requests);
    final stats = _optionalMap(results[0], 'Transaction stats');
    final income = _optionalMap(stats?['income'], 'Income stats');
    final expense = _optionalMap(stats?['expense'], 'Expense stats');
    final budget = _optionalMap(results[1], 'Monthly budget');
    final recurring = _optionalMapList(results[2], 'Recurring transactions');

    final obligations = <DashboardObligation>[];
    if (account.type == 'CREDIT_CARD' && results.length > 3) {
      final card = _optionalMap(results[3], 'Credit card summary');
      final upcoming = _optionalMap(
        card?['upcomingObligation'],
        'Card obligation',
      );
      final dueDate = _date(upcoming?['dueDate']);
      if (upcoming != null && dueDate != null) {
        obligations.add(
          DashboardObligation(
            title: '${account.name} card payment',
            subtitle:
                'Due ${DateFormat('d MMM yyyy', 'en_IN').format(dueDate)}',
            amount: _number(upcoming['amountDue']),
            dueDate: dueDate,
          ),
        );
      }
    }

    for (final transaction in recurring.take(3)) {
      obligations.add(
        DashboardObligation(
          title:
              transaction['description'] is String &&
                  (transaction['description'] as String).isNotEmpty
              ? transaction['description'] as String
              : 'Recurring transaction',
          subtitle: '${account.name} · schedule date unavailable',
          amount: _number(transaction['amount']),
        ),
      );
    }

    return _AccountSummary(
      accountId: account.id,
      income: _number(income?['total']),
      expense:
          (_number(expense?['total']) -
                  _number(stats?['creditCardPurchaseMirrorExpense']))
              .clamp(0, double.infinity),
      budget: _number(budget?['amount']),
      obligations: obligations,
    );
  }

  Future<Object?> _optionalGet(
    String path,
    String warning,
    List<String> warnings, {
    Map<String, String> queryParameters = const {},
  }) async {
    try {
      return await AuthService.instance.getData(
        path,
        queryParameters: queryParameters,
      );
    } on AuthException {
      warnings.add(warning);
      return null;
    }
  }

  static List<Map<String, dynamic>> _mapList(Object? value, String label) {
    if (value is! List) {
      throw DashboardDataException(
        '$label data was returned in an unexpected format.',
      );
    }
    return value.map((item) => _map(item, label)).toList();
  }

  static List<Map<String, dynamic>> _optionalMapList(
    Object? value,
    String label,
  ) {
    if (value == null) return const [];
    return _mapList(value, label);
  }

  static Map<String, dynamic>? _optionalMap(Object? value, String label) {
    if (value == null) return null;
    return _map(value, label);
  }

  static Map<String, dynamic> _map(Object? value, String label) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    throw DashboardDataException(
      '$label data was returned in an unexpected format.',
    );
  }

  static double _number(Object? value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw const DashboardDataException('A financial amount was invalid.');
  }

  static int _integer(Object? value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw const DashboardDataException('A dashboard count was invalid.');
  }

  static String _requiredString(Object? value, String error) {
    if (value is String) return value;
    throw DashboardDataException(error);
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

class _AccountSummary {
  const _AccountSummary({
    required this.accountId,
    required this.income,
    required this.expense,
    required this.budget,
    required this.obligations,
  });

  final String accountId;
  final double income;
  final double expense;
  final double budget;
  final List<DashboardObligation> obligations;
}

({DateTime start, DateTime end}) _currentCreditCardCycle(
  DateTime referenceDate,
  int closingDay,
) {
  final today = referenceDate.toUtc();
  final currentMonthClosing = _creditCardClosingDate(
    today.year,
    today.month,
    closingDay,
  );
  final closingMonthOffset = today.isAfter(currentMonthClosing) ? 1 : 0;
  final cycleEnd = _creditCardClosingDate(
    today.year,
    today.month + closingMonthOffset,
    closingDay,
  );
  final previousCycleEnd = _creditCardClosingDate(
    cycleEnd.year,
    cycleEnd.month - 1,
    closingDay,
  );

  return (
    start: previousCycleEnd.add(const Duration(milliseconds: 1)),
    end: cycleEnd,
  );
}

DateTime _creditCardClosingDate(int year, int month, int closingDay) {
  final lastDay = DateTime.utc(year, month + 1, 0).day;
  return DateTime.utc(
    year,
    month,
    closingDay.clamp(1, lastDay).toInt(),
    23,
    59,
    59,
    999,
  );
}
