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
    icon: 'bank',
  );
  static const creditCard = AccountType(
    code: 'CREDIT_CARD',
    label: 'Credit Card',
    icon: 'card',
  );
  static const card = AccountType(code: 'CARD', label: 'Card', icon: 'card');
  static const cash = AccountType(
    code: 'CASH',
    label: 'Cash Account',
    icon: 'cash',
  );
  static const savings = AccountType(
    code: 'SAVINGS',
    label: 'Savings Account',
    icon: 'savings',
  );
  static const investments = AccountType(
    code: 'INVESTMENTS',
    label: 'Investments',
    icon: 'investments',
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
