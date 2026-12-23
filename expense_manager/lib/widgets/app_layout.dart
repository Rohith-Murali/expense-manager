import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AppLayout extends StatefulWidget {
  const AppLayout({
    required this.userName,
    required this.userEmail,
    required this.selectedSection,
    required this.onSectionSelected,
    required this.onLogout,
    required this.onToggleTheme,
    required this.child,
    super.key,
  });

  final String userName;
  final String userEmail;
  final String selectedSection;
  final ValueChanged<String> onSectionSelected;
  final VoidCallback onLogout;
  final VoidCallback onToggleTheme;
  final Widget child;

  @override
  State<AppLayout> createState() => _AppLayoutState();
}

class _AppLayoutState extends State<AppLayout> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isCollapsed = false;

  static const _items = <_NavigationItem>[
    _NavigationItem('Dashboard', Icons.dashboard_outlined),
    _NavigationItem('Accounts', Icons.account_balance_wallet_outlined),
    _NavigationItem('Budgets', Icons.pie_chart_outline),
    _NavigationItem('Expenses', Icons.south_west),
    _NavigationItem('Income', Icons.north_east),
    _NavigationItem('Transfers', Icons.swap_horiz),
    _NavigationItem('Savings', Icons.savings_outlined),
    _NavigationItem('Repayments', Icons.receipt_long_outlined),
    _NavigationItem('Categories', Icons.category_outlined),
    _NavigationItem('Payment Types', Icons.credit_card_outlined),
    _NavigationItem('Settings', Icons.settings_outlined),
  ];

  Widget _buildBottomNavigationBar() {
    const destinations = <_NavigationItem>[
      _NavigationItem('Dashboard', Icons.home_outlined),
      _NavigationItem('Transactions', Icons.swap_horiz),
      _NavigationItem('Budgets', Icons.pie_chart_outline),
      _NavigationItem('Savings', Icons.savings_outlined),
      _NavigationItem('Reports', Icons.bar_chart_outlined),
    ];
    final selectedIndex = destinations.indexWhere(
      (item) => item.label == widget.selectedSection,
    );
    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark
        ? AppTheme.backgroundSecondary
        : AppTheme.lightCard;
    final selectedColor = isDark
        ? AppTheme.primaryBright
        : AppTheme.primaryDark;
    final unselectedColor = isDark
        ? const Color(0xFFC0D1E2)
        : const Color(0xFF526B7D);

    return Material(
      color: background,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 4),
        child: SizedBox(
          key: const ValueKey('app-bottom-navigation'),
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var index = 0; index < destinations.length; index++)
                  Expanded(
                    child: _buildBottomNavigationItem(
                      item: destinations[index],
                      selected: index == activeIndex,
                      selectedColor: selectedColor,
                      unselectedColor: unselectedColor,
                      selectedBackground: isDark
                          ? const Color(0xFF0B4A52)
                          : const Color(0xFFDDF5EF),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationItem({
    required _NavigationItem item,
    required bool selected,
    required Color selectedColor,
    required Color unselectedColor,
    required Color selectedBackground,
  }) {
    final label = item.label == 'Dashboard' ? 'Home' : item.label;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
      child: Material(
        color: selected ? selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => widget.onSectionSelected(item.label),
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  item.icon,
                  size: 22,
                  color: selected ? selectedColor : unselectedColor,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? selectedColor : unselectedColor,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 850;
        if (isCompact) {
          final drawerWidth = math.min(constraints.maxWidth * 0.84, 320.0);
          return Scaffold(
            key: _scaffoldKey,
            drawer: Drawer(
              width: drawerWidth,
              child: _buildSidebar(compact: true),
            ),
            appBar: _buildTopbar(compact: true),
            body: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: widget.child,
            ),
            bottomNavigationBar: _buildBottomNavigationBar(),
          );
        }

        return Scaffold(
          body: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                width: _isCollapsed ? 80 : 256,
                child: _buildSidebar(compact: false),
              ),
              Expanded(
                child: Column(
                  children: [
                    _buildTopbar(compact: false),
                    Expanded(
                      child: ColoredBox(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: widget.child,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildTopbar({required bool compact}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return PreferredSize(
      preferredSize: Size.fromHeight(compact ? 64 : 52),
      child: Material(
        color: AppTheme.backgroundSecondary,
        child: Container(
          key: const ValueKey('app-topbar'),
          height: compact ? 64 : 52,
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              if (compact)
                IconButton(
                  tooltip: 'Open navigation',
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu),
                )
              else
                IconButton(
                  tooltip: _isCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
                  onPressed: () => setState(() => _isCollapsed = !_isCollapsed),
                  icon: const Icon(Icons.menu),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search transactions...',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      filled: true,
                      fillColor: theme.brightness == Brightness.dark
                          ? const Color(0xFF20364D)
                          : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 12,
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 36,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: isDark
                    ? 'Switch to light mode'
                    : 'Switch to dark mode',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Open profile',
                onSelected: (value) {
                  if (value == 'logout') {
                    widget.onLogout();
                  } else {
                    widget.onSectionSelected(value);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    child: SizedBox(
                      width: 220,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppTheme.primaryFor(context),
                            child: Text(
                              widget.userName.isEmpty
                                  ? '?'
                                  : widget.userName[0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  widget.userEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'Profile',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.person_outline),
                      title: Text('Profile'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'Settings',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.settings_outlined),
                      title: Text('Settings'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'logout',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.logout),
                      title: Text('Log out'),
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppTheme.primary,
                        child: Text(
                          widget.userName.isEmpty
                              ? '?'
                              : widget.userName[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 9),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                widget.userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Icon(Icons.expand_more),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar({required bool compact}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showLabels = compact || !_isCollapsed;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0B1220), Color(0xFF111827)]
              : const [Color(0xFF0A3D3A), Color(0xFF062E2B)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'E',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (showLabels) ...[
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Expense Manager',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ] else
                      const Spacer(),
                    if (compact)
                      IconButton(
                        tooltip: 'Close navigation',
                        onPressed: () => Navigator.of(context).pop(),
                        color: Colors.white,
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0x33FFFFFF)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 10),
                children: [
                  for (final item in _items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Tooltip(
                        message: showLabels ? '' : item.label,
                        child: Material(
                          color: widget.selectedSection == item.label
                              ? AppTheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              widget.onSectionSelected(item.label);
                              if (compact) Navigator.of(context).pop();
                            },
                            child: SizedBox(
                              height: 46,
                              child: Row(
                                mainAxisAlignment: showLabels
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.center,
                                children: [
                                  const SizedBox(width: 12),
                                  Icon(
                                    item.icon,
                                    color: Colors.white,
                                    size: 21,
                                  ),
                                  if (showLabels) ...[
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ] else
                                    const SizedBox(width: 12),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (showLabels)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Version 1.0.0',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem(this.label, this.icon);

  final String label;
  final IconData icon;
}
