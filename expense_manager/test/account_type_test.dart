import 'package:flutter_test/flutter_test.dart';

import 'package:expense_manager/models/account_type.dart';

void main() {
  test('investment accounts are excluded from combined balances', () {
    expect(AccountType.contributesToCombinedBalance('INVESTMENTS'), isFalse);
    expect(AccountType.contributesToCombinedBalance('BANK'), isTrue);
    expect(AccountType.contributesToCombinedBalance('SAVINGS'), isTrue);
    expect(AccountType.contributesToCombinedBalance('CREDIT_CARD'), isTrue);
  });
}
