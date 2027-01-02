import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'app_icon.dart';
import 'app_icons.dart';
import 'icon_catalog.dart';

Future<String?> showIconPicker(BuildContext context, {String? selectedIcon}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => IconPicker(selectedIcon: selectedIcon),
  );
}

class IconPickerField extends StatelessWidget {
  const IconPickerField({
    super.key,
    required this.label,
    required this.iconKey,
    required this.onChanged,
    this.color,
  });

  final String label;
  final String iconKey;
  final ValueChanged<String> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final selected = await showIconPicker(context, selectedIcon: iconKey);
          if (selected != null) onChanged(selected);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.chevron_right),
          ),
          child: Row(
            children: [
              AppIcon(iconKey: iconKey, size: 22, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppIcons.labelFor(iconKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class IconPicker extends StatefulWidget {
  const IconPicker({super.key, required this.selectedIcon});

  final String? selectedIcon;

  @override
  State<IconPicker> createState() => _IconPickerState();
}

class _IconPickerState extends State<IconPicker> {
  late String _selectedIcon;
  String? _selectedGroup;
  String _query = '';

  List<IconCatalogEntry> get _visibleEntries =>
      AppIcons.search(_query, group: _selectedGroup);

  List<String> get _groups =>
      iconCatalog.expand((entry) => entry.groups).toSet().toList();

  @override
  void initState() {
    super.initState();
    _selectedIcon = AppIcons.canonicalKey(widget.selectedIcon);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * .88;
    final selectedEntry = iconCatalog.firstWhere(
      (entry) => entry.key == _selectedIcon,
      orElse: () =>
          iconCatalog.firstWhere((entry) => entry.key == AppIcons.fallbackKey),
    );

    return Container(
      height: maxHeight,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Choose icon',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                AppIcon(
                  iconKey: selectedEntry.key,
                  size: 23,
                  color: AppTheme.primaryFor(context),
                  containerSize: 42,
                  selected: true,
                ),
                const SizedBox(width: 10),
                Text(
                  selectedEntry.name,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: TextField(
              autofocus: false,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search icons',
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedGroup == null,
                    onSelected: (_) => setState(() => _selectedGroup = null),
                  ),
                ),
                for (final group in _groups)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(group),
                      selected: _selectedGroup == group,
                      onSelected: (_) => setState(() {
                        _selectedGroup = _selectedGroup == group ? null : group;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _visibleEntries.isEmpty
                ? Center(
                    child: Text(
                      'No matching icons',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 88,
                          mainAxisExtent: 80,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: _visibleEntries.length,
                    itemBuilder: (context, index) {
                      final entry = _visibleEntries[index];
                      final isSelected = entry.key == _selectedIcon;
                      final accent = AppTheme.primaryFor(context);
                      return Material(
                        color: isSelected
                            ? accent.withValues(alpha: .12)
                            : colorScheme.surfaceContainerHighest.withValues(
                                alpha: .5,
                              ),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setState(() => _selectedIcon = entry.key),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? accent
                                    : colorScheme.outlineVariant,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            padding: const EdgeInsets.all(6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AppIcon(
                                  iconKey: entry.key,
                                  size: 22,
                                  color: isSelected
                                      ? accent
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _selectedIcon),
                    child: const Text('Select'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
