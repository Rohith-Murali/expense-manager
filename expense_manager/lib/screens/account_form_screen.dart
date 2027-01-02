import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icons.dart';
import '../core/icons/icon_color_picker.dart';
import '../core/icons/icon_picker.dart';
import '../models/account_type.dart';
import '../services/account_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';

class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({
    required this.onCancel,
    required this.onSaved,
    this.account,
    super.key,
  });

  final ManagedAccount? account;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  static const _currencies = <String, String>{
    'INR': 'INR (₹)',
    'USD': 'USD (\$)',
    'EUR': 'EUR (€)',
    'GBP': 'GBP (£)',
    'CAD': 'CAD (\$)',
    'AUD': 'AUD (\$)',
  };
  static const _colors = AppTheme.chartPalette;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _creditLimitController;
  late final TextEditingController _closingDayController;
  late final TextEditingController _dueDaysController;
  late AccountType _type;
  late String _icon;
  late String _currency;
  late Color _color;
  bool _iconManuallySelected = false;
  bool _isSaving = false;

  ManagedAccount? get _account => widget.account;

  @override
  void initState() {
    super.initState();
    final account = _account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _balanceController = TextEditingController(
      text: account == null ? '0' : _formatAmount(account.openingBalance),
    );
    _descriptionController = TextEditingController(
      text: account?.description ?? '',
    );
    _creditLimitController = TextEditingController(
      text: account?.creditLimit?.toString() ?? '0',
    );
    _closingDayController = TextEditingController(
      text: account?.statementClosingDay?.toString() ?? '1',
    );
    _dueDaysController = TextEditingController(
      text: account?.paymentDueDays?.toString() ?? '1',
    );
    _type = AccountType.fromCode(account?.type);
    _icon = account == null ? _type.icon : AppIcons.canonicalKey(account.icon);
    _iconManuallySelected = account != null;
    _currency = _currencies.containsKey(account?.currency)
        ? account!.currency
        : 'INR';
    _color = account == null ? _colors.first : _parseColor(account.color);
  }

  String _formatAmount(double value) =>
      value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2);

  Color _parseColor(String value) {
    final hex = value.replaceFirst('#', '');
    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? _colors.first : Color(0xFF000000 | parsed);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _descriptionController.dispose();
    _creditLimitController.dispose();
    _closingDayController.dispose();
    _dueDaysController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'type': _type.code,
        'openingBalance': double.parse(_balanceController.text.trim()),
        'currency': _currency,
        'color': iconColorToHex(_color),
        'icon': _icon,
        'description': _descriptionController.text.trim(),
      };
      if (_type.code == 'CREDIT_CARD') {
        payload.addAll({
          'creditLimit': double.parse(_creditLimitController.text.trim()),
          'statementClosingDay': int.parse(_closingDayController.text.trim()),
          'paymentDueDays': int.parse(_dueDaysController.text.trim()),
        });
      }

      final account = _account;
      if (account == null) {
        await AccountService.instance.createAccount(payload);
      } else {
        await AccountService.instance.updateAccount(account.id, payload);
      }
      if (!mounted) return;
      widget.onSaved();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save account: $error')));
    }
  }

  String? _validateAmount(String? value, {bool allowZero = true}) {
    final amount = double.tryParse(value?.trim() ?? '');
    if (amount == null || !amount.isFinite || amount < 0) {
      return 'Enter a valid non-negative amount.';
    }
    if (!allowZero && amount == 0) return 'Enter an amount greater than zero.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = _account != null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 7, 16, 7),
          child: Row(
            children: [
              CompactBackButton(
                onPressed: widget.onCancel,
                tooltip: 'Back to accounts',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Edit Account' : 'Add Account',
                      style: theme.textTheme.titleLarge,
                    ),
                    if (!isEditing)
                      const Text(
                        'Add New Account',
                        style: TextStyle(fontSize: 0, height: 0),
                      ),
                    Text(
                      isEditing
                          ? 'Update your account details.'
                          : 'Create an account to track your money.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final content = Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Offstage(child: Text('Add New Account')),
                      _label(context, 'Account Name *'),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 50,
                        decoration: _compactDecoration(
                          hintText: 'e.g., HDFC Bank',
                        ),
                        validator: (value) {
                          final name = value?.trim() ?? '';
                          if (name.length < 2) {
                            return 'Enter at least 2 characters.';
                          }
                          if (name.length > 50) {
                            return 'Account name must not exceed 50 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(context, 'Account Type *'),
                                DropdownButtonFormField<AccountType>(
                                  initialValue: _type,
                                  items: [
                                    for (final type in AccountType.values)
                                      DropdownMenuItem(
                                        value: type,
                                        child: Text(type.label),
                                      ),
                                  ],
                                  onChanged: _isSaving
                                      ? null
                                      : (value) {
                                          if (value != null) {
                                            setState(() {
                                              _type = value;
                                              if (!_iconManuallySelected) {
                                                _icon = value.icon;
                                              }
                                            });
                                          }
                                        },
                                  decoration: _compactDecoration(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: IconPickerField(
                              label: 'Account Icon',
                              iconKey: _icon,
                              color: _color,
                              onChanged: (value) => setState(() {
                                _icon = value;
                                _iconManuallySelected = true;
                              }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(context, 'Starting Balance'),
                                TextFormField(
                                  controller: _balanceController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: _compactDecoration(
                                    prefixText: _currencySymbol(_currency),
                                  ),
                                  validator: _validateAmount,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(context, 'Currency'),
                                DropdownButtonFormField<String>(
                                  initialValue: _currency,
                                  items: [
                                    for (final entry in _currencies.entries)
                                      DropdownMenuItem(
                                        value: entry.key,
                                        child: Text(entry.value),
                                      ),
                                  ],
                                  onChanged: _isSaving
                                      ? null
                                      : (value) {
                                          if (value != null) {
                                            setState(() => _currency = value);
                                          }
                                        },
                                  decoration: _compactDecoration(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_type.code == 'CREDIT_CARD') ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label(context, 'Credit Limit'),
                                  TextFormField(
                                    controller: _creditLimitController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    validator: _validateAmount,
                                    decoration: _compactDecoration(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _numberField(
                                'Close Day',
                                _closingDayController,
                                1,
                                31,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _numberField(
                                'Due Days',
                                _dueDaysController,
                                1,
                                60,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      _label(context, 'Account Color'),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final color in _colors)
                            InkWell(
                              onTap: _isSaving
                                  ? null
                                  : () => setState(() => _color = color),
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _color == color
                                        ? theme.colorScheme.onSurface
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: _color == color
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 16,
                                      )
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _label(context, 'Description (Optional)'),
                      TextFormField(
                        controller: _descriptionController,
                        maxLength: 200,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _compactDecoration(
                          hintText: 'Add notes about this account...',
                        ),
                      ),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSaving ? null : widget.onCancel,
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _isSaving ? null : _save,
                              icon: _isSaving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.check, size: 18),
                              label: Text(
                                isEditing ? 'Save Changes' : 'Add Account',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                if (constraints.maxHeight < 450) {
                  return SingleChildScrollView(child: content);
                }
                return Align(alignment: Alignment.topCenter, child: content);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller,
    int minimum,
    int maximum,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, label),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          validator: (value) {
            final number = int.tryParse(value?.trim() ?? '');
            if (number == null || number < minimum || number > maximum) {
              return 'Use $minimum-$maximum.';
            }
            return null;
          },
          decoration: _compactDecoration(),
        ),
      ],
    );
  }

  InputDecoration _compactDecoration({String? hintText, String? prefixText}) =>
      InputDecoration(
        hintText: hintText,
        prefixText: prefixText,
        isDense: true,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      );

  Widget _label(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      label,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}

String _currencySymbol(String currency) {
  final locale = currency == 'INR' ? 'en_IN' : 'en_US';
  return NumberFormat.simpleCurrency(
    name: currency,
    locale: locale,
  ).currencySymbol;
}
