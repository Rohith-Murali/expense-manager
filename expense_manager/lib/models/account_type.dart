class AccountType {
  const AccountType({
    required this.code,
    required this.label,
    required this.icon,
  });

  final String code;
  final String label;
  final String icon;

  static const bank = AccountType(
    code: 'BANK',
    label: 'Bank Account',
    icon: 'landmark',
  );
  static const creditCard = AccountType(
    code: 'CREDIT_CARD',
    label: 'Credit Card',
    icon: 'credit-card',
  );
  static const card = AccountType(
    code: 'CARD',
    label: 'Card',
    icon: 'credit-card',
  );
  static const cash = AccountType(
    code: 'CASH',
    label: 'Cash Account',
    icon: 'banknote',
  );
  static const savings = AccountType(
    code: 'SAVINGS',
    label: 'Savings Account',
    icon: 'piggy-bank',
  );
  static const investments = AccountType(
    code: 'INVESTMENTS',
    label: 'Investments',
    icon: 'chart-no-axes-combined',
  );
  static const wallet = AccountType(
    code: 'WALLET',
    label: 'Wallet',
    icon: 'wallet',
  );
  static const other = AccountType(
    code: 'OTHER',
    label: 'Other',
    icon: 'wallet',
  );

  static const values = [
    bank,
    creditCard,
    card,
    cash,
    savings,
    investments,
    wallet,
    other,
  ];

  static bool contributesToCombinedBalance(String? code) =>
      code != investments.code;

  static AccountType fromCode(String? code) =>
      values.firstWhere((type) => type.code == code, orElse: () => bank);
}
