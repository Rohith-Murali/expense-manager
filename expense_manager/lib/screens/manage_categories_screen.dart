import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/category_service.dart';
import '../theme/app_theme.dart';
import '../widgets/compact_back_button.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({
    required this.accountId,
    required this.accountName,
    required this.onBack,
    this.loadCategories,
    super.key,
  });

  final String accountId;
  final String accountName;
  final VoidCallback onBack;
  final Future<List<ManagedCategory>> Function(String accountId, String type)?
  loadCategories;

  static Future<void> showAddCategoryDialog(
    BuildContext context, {
    required String accountId,
    required String type,
    required Future<void> Function() onSaved,
  }) => showDialog<void>(
    context: context,
    builder: (context) => _CategoryEditorDialog(
      accountId: accountId,
      type: type,
      category: null,
      onSaved: onSaved,
    ),
  );

  static Future<void> showAddSubcategoryDialog(
    BuildContext context, {
    required String accountId,
    required String categoryId,
    String? parentCategoryName,
    required Future<void> Function() onSaved,
  }) => showDialog<void>(
    context: context,
    builder: (context) => _SubcategoryEditorDialog(
      accountId: accountId,
      categoryId: categoryId,
      parentCategoryName: parentCategoryName,
      subcategory: null,
      onSaved: onSaved,
    ),
  );

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  String _type = 'expense';
  String _query = '';
  List<ManagedCategory> _categories = const [];
  Set<String> _expanded = <String>{};
  bool _isLoading = true;
  bool _isSeeding = false;
  String? _error;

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
      final loader =
          widget.loadCategories ?? CategoryService.instance.loadCategories;
      final categories = await loader(widget.accountId, _type);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoading = false;
        _error = null;
        if (_expanded.isEmpty && categories.isNotEmpty) {
          _expanded = {categories.first.id};
        }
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
      await CategoryService.instance.seedDefaults(widget.accountId);
      if (!mounted) return;
      await _load(showLoading: false);
      if (!mounted) return;
      _message('Default categories added.');
    } on Exception catch (error) {
      if (mounted) _message('Could not add defaults: $error');
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  List<ManagedCategory> get _visibleCategories {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _categories;
    return _categories
        .where(
          (category) =>
              category.name.toLowerCase().contains(query) ||
              category.subcategories.any(
                (subcategory) => subcategory.name.toLowerCase().contains(query),
              ),
        )
        .toList();
  }

  Future<void> _openEditor([ManagedCategory? category]) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _CategoryEditorDialog(
        accountId: widget.accountId,
        type: _type,
        category: category,
        onSaved: () => _load(showLoading: false),
      ),
    );
  }

  Future<void> _deleteCategory(ManagedCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          'Delete ${category.name} and its subcategories? Transactions may be moved to Others.',
        ),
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
      await CategoryService.instance.deleteCategoryWithConfirmation(
        widget.accountId,
        category.id,
      );
      if (!mounted) return;
      await _load(showLoading: false);
      if (mounted) _message('Category deleted.');
    } on AuthException catch (error) {
      final count = _transactionMoveCount(error);
      if (count == null || !mounted) {
        if (mounted) _message('Could not delete category: $error');
        return;
      }
      final move = await _confirmTransactionMove(
        title: 'Move transactions before deleting?',
        message:
            'This category has $count transaction${count == 1 ? '' : 's'}. '
            'Move them to Others - None and delete the category?',
      );
      if (move != true || !mounted) return;
      try {
        await CategoryService.instance.deleteCategoryWithConfirmation(
          widget.accountId,
          category.id,
          confirmTransactions: true,
        );
        if (!mounted) return;
        await _load(showLoading: false);
        if (mounted) _message('Transactions moved and category deleted.');
      } on Exception catch (retryError) {
        if (mounted) _message('Could not delete category: $retryError');
      }
    } on Exception catch (error) {
      if (mounted) _message('Could not delete category: $error');
    }
  }

  Future<void> _deleteSubcategory(
    ManagedCategory category,
    ManagedSubcategory subcategory,
  ) async {
    try {
      await CategoryService.instance.deleteSubcategoryWithConfirmation(
        widget.accountId,
        category.id,
        subcategory.id,
      );
      if (mounted) await _load(showLoading: false);
    } on AuthException catch (error) {
      final count = _transactionMoveCount(error);
      if (count == null || !mounted) {
        if (mounted) _message('Could not delete subcategory: $error');
        return;
      }
      final move = await _confirmTransactionMove(
        title: 'Move transactions before deleting?',
        message:
            'This subcategory has $count transaction${count == 1 ? '' : 's'}. '
            'Move them to the parent category’s None subcategory and delete it?',
      );
      if (move != true || !mounted) return;
      try {
        await CategoryService.instance.deleteSubcategoryWithConfirmation(
          widget.accountId,
          category.id,
          subcategory.id,
          confirmTransactions: true,
        );
        if (mounted) await _load(showLoading: false);
      } on Exception catch (retryError) {
        if (mounted) _message('Could not delete subcategory: $retryError');
      }
    } on Exception catch (error) {
      if (mounted) _message('Could not delete subcategory: $error');
    }
  }

  Future<void> _openSubcategoryEditor(
    ManagedCategory category,
    ManagedSubcategory subcategory,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _SubcategoryEditorDialog(
        accountId: widget.accountId,
        categoryId: category.id,
        parentCategoryName: category.name,
        subcategory: subcategory,
        onSaved: () => _load(showLoading: false),
      ),
    );
  }

  Future<void> _openAddSubcategory(ManagedCategory category) async {
    await ManageCategoriesScreen.showAddSubcategoryDialog(
      context,
      accountId: widget.accountId,
      categoryId: category.id,
      parentCategoryName: category.name,
      onSaved: () async {
        if (!mounted) return;
        setState(() => _expanded.add(category.id));
        await _load(showLoading: false);
      },
    );
  }

  Future<bool?> _confirmTransactionMove({
    required String title,
    required String message,
  }) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('No'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Yes, move them'),
        ),
      ],
    ),
  );

  int? _transactionMoveCount(AuthException error) {
    final details = error.details;
    if (details is Map && details['requiresTransactionMove'] == true) {
      final count = details['transactionCount'];
      if (count is num) return count.toInt();
    }
    return null;
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final categories = _visibleCategories;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _PageHeader(accountName: widget.accountName, onBack: widget.onBack),
          const SizedBox(height: 14),
          _TypeToggle(
            value: _type,
            onChanged: (value) {
              setState(() {
                _type = value;
                _expanded = <String>{};
              });
              _load();
            },
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search categories...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          _SeedCard(isLoading: _isSeeding, onTap: _seedDefaults),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.layers_outlined,
                color: AppTheme.primaryFor(context),
                size: 22,
              ),
              const SizedBox(width: 9),
              Text(
                'Categories (${categories.length})',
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
          else if (categories.isEmpty)
            _EmptyCard(onAdd: () => _openEditor())
          else
            ...categories.map(
              (category) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CategoryCard(
                  category: category,
                  expanded: _expanded.contains(category.id),
                  onToggle: () => setState(() {
                    if (_expanded.contains(category.id)) {
                      _expanded.remove(category.id);
                    } else {
                      _expanded.add(category.id);
                    }
                  }),
                  onEdit: () => _openEditor(category),
                  onDelete: () => _deleteCategory(category),
                  onAddSubcategory: () => _openAddSubcategory(category),
                  onEditSubcategory: (subcategory) =>
                      _openSubcategoryEditor(category, subcategory),
                  onDeleteSubcategory: (subcategory) =>
                      _deleteSubcategory(category, subcategory),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.accountName, required this.onBack});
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
              'Manage Categories',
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

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 38,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: AppTheme.cardFor(context),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.borderFor(context)),
    ),
    child: Row(
      children: [
        _ToggleItem(
          label: 'Expense',
          selected: value == 'expense',
          onTap: () => onChanged('expense'),
        ),
        _ToggleItem(
          label: 'Income',
          selected: value == 'income',
          onTap: () => onChanged('income'),
        ),
      ],
    ),
  );
}

class _ToggleItem extends StatelessWidget {
  const _ToggleItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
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
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.textSecondaryFor(context),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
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
            _CategoryIcon(icon: 'layers'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seed Default Categories',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Add a set of common categories and subcategories',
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
                    size: 25,
                  ),
          ],
        ),
      ),
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.expanded,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onAddSubcategory,
    required this.onEditSubcategory,
    required this.onDeleteSubcategory,
  });
  final ManagedCategory category;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddSubcategory;
  final ValueChanged<ManagedSubcategory> onEditSubcategory;
  final ValueChanged<ManagedSubcategory> onDeleteSubcategory;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppTheme.cardDecoration(
      context,
      radius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                _CategoryIcon(
                  icon: category.icon,
                  color: _parseColor(category.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${category.subcategories.length} subcategories',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 21,
                ),
                IconButton(
                  onPressed: onAddSubcategory,
                  tooltip: 'Add subcategory to ${category.name}',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.add,
                    color: AppTheme.primaryFor(context),
                    size: 18,
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: AppTheme.primaryFor(context),
                    size: 20,
                  ),
                  tooltip: 'Edit ${category.name}',
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline,
                    color: AppTheme.expenseFor(context),
                    size: 21,
                  ),
                  tooltip: 'Delete ${category.name}',
                ),
              ],
            ),
          ),
        ),
        if (expanded && category.subcategories.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 10, 8),
            child: Column(
              children: category.subcategories
                  .map(
                    (subcategory) => _SubcategoryRow(
                      subcategory: subcategory,
                      onEdit: () => onEditSubcategory(subcategory),
                      onDelete: () => onDeleteSubcategory(subcategory),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    ),
  );
}

class _SubcategoryRow extends StatelessWidget {
  const _SubcategoryRow({
    required this.subcategory,
    required this.onEdit,
    required this.onDelete,
  });
  final ManagedSubcategory subcategory;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    decoration: BoxDecoration(
      border: Border(left: BorderSide(color: AppTheme.borderFor(context))),
    ),
    padding: const EdgeInsets.only(left: 10),
    child: Row(
      children: [
        Icon(
          _iconFor(subcategory.icon),
          color: AppTheme.primaryFor(context),
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            subcategory.name,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        IconButton(
          onPressed: onEdit,
          icon: Icon(
            Icons.edit_outlined,
            color: AppTheme.primaryFor(context),
            size: 18,
          ),
          tooltip: 'Edit ${subcategory.name}',
        ),
        IconButton(
          onPressed: onDelete,
          icon: Icon(
            Icons.delete_outline,
            color: AppTheme.expenseFor(context),
            size: 19,
          ),
          tooltip: 'Delete ${subcategory.name}',
        ),
      ],
    ),
  );
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    required this.accountId,
    required this.type,
    required this.category,
    required this.onSaved,
  });
  final String accountId;
  final String type;
  final ManagedCategory? category;
  final Future<void> Function() onSaved;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _nameController;
  late String _type;
  late String _icon;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _nameController = TextEditingController(text: category?.name ?? '');
    _type = category?.type ?? widget.type;
    _icon = category?.icon ?? 'food';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final service = CategoryService.instance;
      final payload = <String, dynamic>{
        'name': name,
        'type': _type,
        'icon': _icon,
        'color': '#00BFA6',
      };
      if (widget.category == null) {
        await service.createCategory(widget.accountId, payload);
      } else {
        await service.updateCategory(widget.accountId, widget.category!.id, {
          'name': name,
          'icon': _icon,
          'color': widget.category!.color,
          'isActive': true,
        });
      }
      if (!mounted) return;
      Navigator.pop(context);
      await widget.onSaved();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save category: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.category == null ? 'Add Category' : 'Edit Category',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            _TypeToggle(
              value: _type,
              onChanged: (value) => setState(() => _type = value),
            ),
            const SizedBox(height: 14),
            Text(
              'Category Name *',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 5),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g., Food & Dining',
                prefixIcon: Icon(Icons.restaurant_menu),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Text('Icon', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _iconChoices
                  .map(
                    (item) => _IconChoice(
                      icon: item,
                      selected: item == _icon,
                      onTap: () => setState(() => _icon = item),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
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
                        : const Text('Save Category'),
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

class _SubcategoryEditorDialog extends StatefulWidget {
  const _SubcategoryEditorDialog({
    required this.accountId,
    required this.categoryId,
    required this.subcategory,
    required this.onSaved,
    this.parentCategoryName,
  });
  final String accountId;
  final String categoryId;
  final ManagedSubcategory? subcategory;
  final Future<void> Function() onSaved;
  final String? parentCategoryName;

  @override
  State<_SubcategoryEditorDialog> createState() =>
      _SubcategoryEditorDialogState();
}

class _SubcategoryEditorDialogState extends State<_SubcategoryEditorDialog> {
  late final TextEditingController _nameController;
  late String _icon;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.subcategory?.name ?? '',
    );
    _icon = widget.subcategory?.icon ?? 'coffee';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final payload = {
        'name': name,
        'icon': _icon,
        'color': widget.subcategory?.color ?? '#00BFA6',
      };
      if (widget.subcategory == null) {
        await CategoryService.instance.createSubcategory(
          widget.accountId,
          widget.categoryId,
          payload,
        );
      } else {
        await CategoryService.instance.updateSubcategory(
          widget.accountId,
          widget.categoryId,
          widget.subcategory!.id,
          {...payload, 'isActive': true},
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      await widget.onSaved();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save subcategory: $error')),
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
                    widget.subcategory == null
                        ? 'Add Subcategory'
                        : 'Edit Subcategory',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (widget.parentCategoryName != null) ...[
              Text(
                'Category: ${widget.parentCategoryName}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Subcategory Name *',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 5),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g., Groceries',
                prefixIcon: Icon(Icons.local_cafe_outlined),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),
            Text('Icon', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _subcategoryIconChoices
                  .map(
                    (item) => _IconChoice(
                      icon: item,
                      selected: item == _icon,
                      onTap: () => setState(() => _icon = item),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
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
                        : Text(
                            widget.subcategory == null
                                ? 'Add Subcategory'
                                : 'Save Subcategory',
                          ),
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

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? AppTheme.primaryFor(context).withValues(alpha: .18)
            : AppTheme.cardFor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected
              ? AppTheme.primaryFor(context)
              : AppTheme.borderFor(context),
        ),
      ),
      child: Icon(
        _iconFor(icon),
        color: selected
            ? AppTheme.primaryFor(context)
            : AppTheme.textSecondaryFor(context),
        size: 21,
      ),
    ),
  );
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.icon, this.color});
  final String icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppTheme.primaryFor(context);
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: AppTheme.isDark(context) ? .18 : .14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(_iconFor(icon), color: tint, size: 23),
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
          'No categories yet',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: onAdd, child: const Text('Add category')),
      ],
    ),
  );
}

const _iconChoices = <String>[
  'food',
  'transport',
  'home',
  'utilities',
  'health',
  'groceries',
  'bills',
  'salary',
];
const _subcategoryIconChoices = <String>[
  'groceries',
  'coffee',
  'food',
  'transport',
  'bills',
  'health',
];

IconData _iconFor(String value) => switch (value) {
  'food' || 'restaurant' => Icons.restaurant_menu,
  'groceries' => Icons.shopping_cart_outlined,
  'transport' || 'car' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'utilities' || 'electricity' => Icons.bolt_outlined,
  'health' => Icons.favorite_border,
  'bills' => Icons.receipt_long_outlined,
  'salary' || 'payments' => Icons.payments_outlined,
  'coffee' => Icons.local_cafe_outlined,
  'layers' => Icons.layers_outlined,
  'other' => Icons.more_horiz,
  _ => Icons.category_outlined,
};

Color _parseColor(String value) {
  final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
  return parsed == null ? AppTheme.primary : Color(0xFF000000 | parsed);
}
