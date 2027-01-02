import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    required this.transaction,
    this.dense = false,
    this.onTap,
    super.key,
  });

  final AccountTransaction transaction;
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isIncome =
        transaction.type == 'income' || transaction.type == 'transfer-in';
    final isExpense =
        transaction.type == 'expense' || transaction.type == 'transfer-out';
    final isTransfer =
        transaction.type == 'transfer-in' || transaction.type == 'transfer-out';
    final color = isIncome
        ? AppTheme.incomeFor(context)
        : isExpense
        ? AppTheme.expenseFor(context)
        : AppTheme.transferFor(context);
    final paymentType =
        transaction.paymentType ?? (isTransfer ? 'Bank Transfer' : 'Payment');
    final paymentTypeIcon =
        transaction.paymentTypeIcon ?? (isTransfer ? 'bank' : null);
    final categoryColor = parseHexColor(transaction.categoryColor) ?? color;
    final paymentTypeColor =
        parseHexColor(transaction.paymentTypeColor) ??
        AppTheme.primaryFor(context);
    final categoryTitle = isTransfer
        ? 'Transfer'
        : transaction.category ?? _transactionTypeLabel(transaction.type);
    final amountPrefix = isIncome
        ? '+'
        : isExpense
        ? '-'
        : '';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360;
        final amountWidth = isCompact ? 82.0 : 100.0;
        final iconSize = isCompact ? 38.0 : 44.0;
        final row = Row(
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                isTransfer
                    ? Icons.swap_horiz
                    : _categoryIcon(transaction.categoryIcon),
                color: categoryColor,
                size: isCompact ? 21 : 23,
              ),
            ),
            SizedBox(width: isCompact ? 7 : 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: categoryTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (!isTransfer &&
                            transaction.subcategory != null &&
                            transaction.subcategory!.isNotEmpty) ...[
                          TextSpan(
                            text: '  ›  ',
                            style: TextStyle(
                              color: _mutedColor(context),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          TextSpan(
                            text: transaction.subcategory,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ],
                      style: TextStyle(
                        color: _textColor(context),
                        fontSize: 13,
                      ),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    transaction.description.isEmpty
                        ? 'No description'
                        : transaction.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _secondaryColor(context),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: isCompact ? 6 : 8),
            SizedBox(
              width: amountWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '$amountPrefix${_currencyFormat.format(transaction.amount)}',
                      style: TextStyle(
                        color: color,
                        fontSize: dense ? 12 : (isCompact ? 13 : 15),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Tooltip(
                        message: paymentType,
                        child: Icon(
                          _paymentIcon(paymentTypeIcon, paymentType),
                          color: paymentTypeColor,
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Bal: ${_currencyFormat.format(transaction.balanceAfter)}',
                              style: TextStyle(
                                color: _secondaryColor(context),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );

        if (dense) {
          final content = Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: row,
          );
          if (onTap == null) return content;
          return Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, child: content),
          );
        }

        final content = Container(
          decoration: BoxDecoration(
            gradient: AppTheme.cardGradientFor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor(context)),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.shadow
                    .withValues(alpha: AppTheme.isDark(context) ? .16 : .06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Row(
              children: [
                Container(width: 4, color: color),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 8 : 12,
                      vertical: 12,
                    ),
                    child: row,
                  ),
                ),
              ],
            ),
          ),
        );
        if (onTap == null) return content;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: content,
          ),
        );
      },
    );
  }
}

IconData _categoryIcon(String? identifier) => switch (identifier) {
  'food' => Icons.restaurant_menu,
  'groceries' => Icons.shopping_cart_outlined,
  'transport' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'health' => Icons.health_and_safety_outlined,
  'salary' || 'badgeDollar' => Icons.payments_outlined,
  'business' => Icons.business_center_outlined,
  'freelance' || 'gadgets' => Icons.laptop_outlined,
  'interest' || 'bank' => Icons.account_balance_outlined,
  'gift' => Icons.card_giftcard_outlined,
  'travel' => Icons.flight_outlined,
  'education' => Icons.school_outlined,
  'bills' => Icons.receipt_long_outlined,
  'internet' => Icons.wifi_outlined,
  'tools' => Icons.build_outlined,
  'savings' => Icons.savings_outlined,
  'target' => Icons.track_changes,
  'coins' => Icons.monetization_on_outlined,
  'umbrella' => Icons.umbrella_outlined,
  'package' => Icons.inventory_2_outlined,
  'utilities' || 'electricity' => Icons.bolt_outlined,
  'housePlug' => Icons.power_outlined,
  'phone' || 'mobile' => Icons.smartphone_outlined,
  'television' => Icons.tv_outlined,
  'coffee' => Icons.coffee_outlined,
  'soup' => Icons.soup_kitchen_outlined,
  'apple' => Icons.apple_outlined,
  'shoppingBag' => Icons.shopping_bag_outlined,
  'building' => Icons.apartment_outlined,
  'walletCards' || 'wallet' => Icons.account_balance_wallet_outlined,
  'cash' => Icons.payments_outlined,
  'card' => Icons.credit_card_outlined,
  'train' => Icons.train_outlined,
  'music' => Icons.music_note_outlined,
  'bike' => Icons.pedal_bike_outlined,
  'dress' => Icons.checkroom_outlined,
  'none' => Icons.block_outlined,
  'others' || 'other' || null => Icons.category_outlined,
  _ => Icons.category_outlined,
};

IconData _paymentIcon(String? identifier, String label) {
  final icon = switch (identifier) {
    'mobile' => Icons.smartphone_outlined,
    'cash' => Icons.payments_outlined,
    'card' => Icons.credit_card_outlined,
    'bank' => Icons.account_balance_outlined,
    _ => null,
  };
  if (icon != null) return icon;

  final normalizedLabel = label.toLowerCase();
  if (normalizedLabel.contains('upi')) return Icons.smartphone_outlined;
  if (normalizedLabel.contains('cash')) return Icons.payments_outlined;
  if (normalizedLabel.contains('card')) return Icons.credit_card_outlined;
  if (normalizedLabel.contains('bank') ||
      normalizedLabel.contains('transfer')) {
    return Icons.account_balance_outlined;
  }
  return Icons.payment_outlined;
}

String _transactionTypeLabel(String type) {
  if (type.isEmpty) return 'Transaction';
  return type
      .split('-')
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

final _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

Color _textColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textPrimary : AppTheme.lightTextPrimary;

Color _mutedColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.textMuted : AppTheme.lightTextMuted;

Color _secondaryColor(BuildContext context) => AppTheme.isDark(context)
    ? AppTheme.textSecondary
    : AppTheme.lightTextSecondary;

Color _borderColor(BuildContext context) =>
    AppTheme.isDark(context) ? AppTheme.border : AppTheme.lightBorder;
