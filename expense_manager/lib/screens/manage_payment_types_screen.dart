import 'package:material_ui/material_ui.dart';

import '../core/icons/app_icon.dart';
import '../core/icons/app_icons.dart';
import '../core/icons/icon_color_picker.dart';
import '../core/icons/icon_picker.dart';
import '../services/payment_type_service.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';
import '../widgets/compact_back_button.dart';

class ManagePaymentTypesScreen extends StatefulWidget {
  const ManagePaymentTypesScreen({
    required this.accountId,
    required this.accountName,
    required this.onBack,
    super.key,
  });

  final String accountId;
  final String accountName;
  final VoidCallback onBack;

  static Future<void> showAddDialog(
    BuildContext context, {
    required String accountId,
    required String type,
    required Future<void> Function() onSaved,
  }) => showDialog<void>(
    context: context,
    builder: (context) => _PaymentTypeEditorDialog(
      accountId: accountId,
      item: null,
      type: type,
      onSaved: onSaved,
    ),
  );

  @override
  State<ManagePaymentTypesScreen> createState() =>
      _ManagePaymentTypesScreenState();
}

class _ManagePaymentTypesScreenState extends State<ManagePaymentTypesScreen> {
  List<ManagedPaymentType> _items = const [];
  String _type = 'expense';
  String? _error;
  bool _isLoading = true;
  bool _isSeeding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final items = await PaymentTypeService.instance.loadPaymentTypes(
        widget.accountId,
        type: _type,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
        _error = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _seedDefaults() async {
    setState(() => _isSeeding = true);
    try {
      await PaymentTypeService.instance.seedDefaults(widget.accountId);
      if (!mounted) return;
      await _load(showLoading: false);
      if (mounted) _message('Default payment types added.');
    } on Exception catch (error) {
      if (mounted) _message('Could not add defaults: $error');
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  Future<void> _openEditor([ManagedPaymentType? item]) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _PaymentTypeEditorDialog(
        accountId: widget.accountId,
        item: item,
        onSaved: () => _load(showLoading: false),
      ),
    );
  }

  Future<void> _delete(ManagedPaymentType item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete payment type?'),
        content: Text('Delete ${item.name} from this account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.errorFor(context),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await PaymentTypeService.instance.deletePaymentType(
        widget.accountId,
        item.id,
      );
      if (!mounted) return;
      await _load(showLoading: false);
      if (mounted) _message('Payment type deleted.');
    } on Exception catch (error) {
      if (mounted) _message('Could not delete payment type: $error');
    }
  }

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    color: AppTheme.primaryFor(context),
    backgroundColor: Theme.of(context).colorScheme.surface,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _Header(accountName: widget.accountName, onBack: widget.onBack),
        const SizedBox(height: 16),
        _PaymentTypeToggle(
          value: _type,
          onChanged: (value) {
            setState(() => _type = value);
            _load();
          },
        ),
        const SizedBox(height: 12),
        _SeedCard(isLoading: _isSeeding, onTap: _seedDefaults),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              Icons.credit_card_outlined,
              color: AppTheme.primaryFor(context),
              size: 22,
            ),
            const SizedBox(width: 9),
            Text(
              'Payment Types (${_items.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorCard(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          _EmptyCard(onAdd: () => _openEditor())
        else
          ..._items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PaymentTypeCard(
                item: item,
                onEdit: () => _openEditor(item),
                onDelete: () => _delete(item),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.accountName, required this.onBack});
  final String accountName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CompactBackButton(onPressed: onBack, tooltip: 'Back to account settings'),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manage Payment Types',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(accountName, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      IconButton(
        onPressed: () {},
        icon: const Icon(Icons.more_vert),
        tooltip: 'More options',
      ),
    ],
  );
}

class _SeedCard extends StatelessWidget {
  const _SeedCard({required this.isLoading, required this.onTap});
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        decoration: AppTheme.cardDecoration(
          context,
          highlighted: true,
          radius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            _PaymentIcon(icon: 'layers'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seed Default Payment Types',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Add common payment types like Cash, UPI, Card, Bank Transfer, etc.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.chevron_right,
                    color: AppTheme.textPrimaryFor(context),
                  ),
          ],
        ),
      ),
    ),
  );
}

class _PaymentTypeCard extends StatelessWidget {
  const _PaymentTypeCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });
  final ManagedPaymentType item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppTheme.cardDecoration(
      context,
      radius: BorderRadius.circular(14),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Row(
      children: [
        _PaymentIcon(
          icon: item.icon,
          color: parseHexColor(item.color) ?? AppTheme.primaryFor(context),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: Theme.of(context).textTheme.titleMedium),
              Text(
                item.description.isEmpty
                    ? _iconLabel(item.icon)
                    : item.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        if (item.isDefault)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryFor(context).withValues(alpha: .14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Default',
              style: TextStyle(
                color: AppTheme.primaryFor(context),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        IconButton(
          onPressed: onEdit,
          icon: Icon(
            Icons.edit_outlined,
            color: AppTheme.primaryFor(context),
            size: 20,
          ),
          tooltip: 'Edit ${item.name}',
        ),
        IconButton(
          onPressed: onDelete,
          icon: Icon(
            Icons.delete_outline,
            color: AppTheme.expenseFor(context),
            size: 21,
          ),
          tooltip: 'Delete ${item.name}',
        ),
      ],
    ),
  );
}

class _PaymentTypeEditorDialog extends StatefulWidget {
  const _PaymentTypeEditorDialog({
    required this.accountId,
    required this.item,
    required this.onSaved,
    this.type = 'expense',
  });
  final String accountId;
  final ManagedPaymentType? item;
  final Future<void> Function() onSaved;
  final String type;

  @override
  State<_PaymentTypeEditorDialog> createState() =>
      _PaymentTypeEditorDialogState();
}

class _PaymentTypeEditorDialogState extends State<_PaymentTypeEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _type;
  late String _icon;
  late Color _color;
  late bool _isDefault;
  bool _iconManuallySelected = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.item?.description ?? '',
    );
    _type = widget.item?.type ?? widget.type;
    _icon = widget.item == null
        ? AppIcons.defaultForPaymentType('')
        : AppIcons.canonicalKey(widget.item!.icon);
    _color = parseHexColor(widget.item?.color) ?? AppTheme.chartPalette.first;
    _iconManuallySelected = widget.item != null;
    _isDefault = widget.item?.isDefault ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'name': name,
        'type': _type,
        'icon': _icon,
        'color': iconColorToHex(_color),
        'description': _descriptionController.text.trim(),
        'isDefault': _isDefault,
      };
      if (widget.item == null) {
        await PaymentTypeService.instance.createPaymentType(
          widget.accountId,
          payload,
        );
      } else {
        await PaymentTypeService.instance.updatePaymentType(
          widget.accountId,
          widget.item!.id,
          {
            'name': name,
            'type': _type,
            'icon': _icon,
            'color': iconColorToHex(_color),
            'description': _descriptionController.text.trim(),
            'isDefault': _isDefault,
            'isActive': true,
          },
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      await widget.onSaved();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save payment type: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.item == null
                        ? 'Add Payment Type'
                        : 'Edit Payment Type',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              'Payment Type Name *',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 5),
            TextField(
              controller: _nameController,
              onChanged: (value) {
                if (!_iconManuallySelected) {
                  setState(() => _icon = AppIcons.defaultForPaymentType(value));
                }
              },
              decoration: const InputDecoration(
                hintText: 'e.g., Credit Card',
                prefixIcon: Icon(Icons.credit_card_outlined),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Text('Type *', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 5),
            _PaymentTypeToggle(
              value: _type,
              onChanged: (value) => setState(() => _type = value),
            ),
            const SizedBox(height: 14),
            IconPickerField(
              label: 'Icon',
              iconKey: _icon,
              color: _color,
              onChanged: (value) => setState(() {
                _icon = value;
                _iconManuallySelected = true;
              }),
            ),
            const SizedBox(height: 14),
            IconColorPicker(
              label: 'Color',
              color: _color,
              onChanged: (value) => setState(() => _color = value),
            ),
            const SizedBox(height: 14),
            Text(
              'Description (Optional)',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 5),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Add a short description...',
                isDense: true,
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Set as Default',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              subtitle: const Text(
                'Use this as the default payment type for new transactions.',
              ),
              value: _isDefault,
              onChanged: (value) => setState(() => _isDefault = value),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Payment Type'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _PaymentTypeToggle extends StatelessWidget {
  const _PaymentTypeToggle({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: AppTheme.cardFor(context),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.borderFor(context)),
    ),
    child: Row(
      children: [
        _PaymentTypeToggleItem(
          label: 'Expense',
          icon: Icons.arrow_downward,
          selected: value == 'expense',
          onTap: () => onChanged('expense'),
        ),
        _PaymentTypeToggleItem(
          label: 'Income',
          icon: Icons.arrow_upward,
          selected: value == 'income',
          onTap: () => onChanged('income'),
        ),
      ],
    ),
  );
}

class _PaymentTypeToggleItem extends StatelessWidget {
  const _PaymentTypeToggleItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppTheme.primaryGradientFor(context) : null,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? Colors.white
                  : AppTheme.textSecondaryFor(context),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : AppTheme.textSecondaryFor(context),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PaymentIcon extends StatelessWidget {
  const _PaymentIcon({required this.icon, this.color});
  final String icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppTheme.primaryFor(context);
    return AppIcon(
      iconKey: icon,
      size: 24,
      color: tint,
      containerSize: 46,
      containerColor: tint.withValues(
        alpha: AppTheme.isDark(context) ? .18 : .14,
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        Icon(Icons.error_outline, color: AppTheme.errorFor(context), size: 36),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(
          'No payment types yet',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: onAdd, child: const Text('Add payment type')),
      ],
    ),
  );
}

String _iconLabel(String value) => switch (AppIcons.canonicalKey(value)) {
  'smartphone' => 'UPI / Wallet',
  'banknote' => 'Physical Cash',
  'landmark' => 'Bank Transfer / NEFT / RTGS',
  'credit-card' => 'Card',
  _ => AppIcons.labelFor(value),
};
