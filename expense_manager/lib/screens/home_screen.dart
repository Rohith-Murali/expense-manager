import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/dashboard_service.dart';
import '../widgets/app_layout.dart';
import 'account_details_screen.dart';
import 'account_settings_screen.dart';
import 'manage_categories_screen.dart';
import 'manage_payment_types_screen.dart';
import 'accounts_screen.dart';
import 'all_transactions_screen.dart';
import 'analytics_screen.dart';
import 'budget_screen.dart';
import 'credit_card_details_screen.dart';
import 'dashboard_screen.dart';
import 'repayments_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.user,
    required this.onLogout,
    required this.onToggleTheme,
    super.key,
  });

  final Map<String, dynamic> user;
  final VoidCallback onLogout;
  final VoidCallback onToggleTheme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedSection = 'Dashboard';
  DashboardAccount? _openedAccount;
  bool _showAllTransactions = false;
  bool _showBudgetScreen = false;
  bool _showAnalyticsScreen = false;
  bool _showRepaymentsScreen = false;
  bool _showAccountSettings = false;
  bool _showManageCategories = false;
  bool _showManagePaymentTypes = false;
  bool _isLoggingOut = false;

  bool get _hasInAppBackTarget =>
      _showManageCategories ||
      _showManagePaymentTypes ||
      _showAccountSettings ||
      _showBudgetScreen ||
      _showAnalyticsScreen ||
      _showAllTransactions ||
      _openedAccount != null ||
      _showRepaymentsScreen ||
      _selectedSection != 'Dashboard';

  void _handleSystemBack() {
    if (_showManageCategories || _showManagePaymentTypes) {
      setState(() {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
      });
    } else if (_showAccountSettings) {
      setState(() => _showAccountSettings = false);
    } else if (_showBudgetScreen ||
        _showAnalyticsScreen ||
        _showAllTransactions) {
      setState(() {
        _showBudgetScreen = false;
        _showAnalyticsScreen = false;
        _showAllTransactions = false;
      });
    } else if (_openedAccount != null) {
      setState(() {
        _openedAccount = null;
        _showBudgetScreen = false;
        _showAnalyticsScreen = false;
        _showAllTransactions = false;
        _showRepaymentsScreen = false;
      });
    } else if (_showRepaymentsScreen || _selectedSection != 'Dashboard') {
      _selectSection('Dashboard');
    }
  }

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    try {
      await AuthService.instance.logout();
      if (mounted) widget.onLogout();
    } on Exception catch (error) {
      if (!mounted) return;
      widget.onLogout();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Signed out locally. ${error.toString()}')),
      );
    }
  }

  void _selectSection(String section) {
    setState(() {
      if (section == 'Transactions' && _openedAccount != null) {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
        _showAccountSettings = false;
        _showBudgetScreen = false;
        _showAnalyticsScreen = false;
        _showRepaymentsScreen = false;
        _showAllTransactions = true;
      } else if (section == 'Budgets' && _openedAccount != null) {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
        _showAccountSettings = false;
        _showAllTransactions = false;
        _showBudgetScreen = true;
        _showAnalyticsScreen = false;
      } else if (section == 'Reports' && _openedAccount != null) {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
        _showAccountSettings = false;
        _showAllTransactions = false;
        _showBudgetScreen = false;
        _showAnalyticsScreen = true;
        _showRepaymentsScreen = false;
      } else if (section == 'Repayments') {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
        _showAccountSettings = false;
        _openedAccount = null;
        _showAllTransactions = false;
        _showBudgetScreen = false;
        _showAnalyticsScreen = false;
        _showRepaymentsScreen = true;
      } else {
        _showManageCategories = false;
        _showManagePaymentTypes = false;
        _showAccountSettings = false;
        _openedAccount = null;
        _showAllTransactions = false;
        _showBudgetScreen = false;
        _showAnalyticsScreen = false;
        _showRepaymentsScreen = false;
        _selectedSection = section == 'Budgets' ? 'Accounts' : section;
      }
    });
  }

  void _openAccount(DashboardAccount account) {
    setState(() {
      _openedAccount = account;
      _showAllTransactions = false;
      _showBudgetScreen = false;
      _showAnalyticsScreen = false;
      _showRepaymentsScreen = false;
      _showAccountSettings = false;
      _showManageCategories = false;
      _showManagePaymentTypes = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name'] as String? ?? 'there';
    final email = widget.user['email'] as String? ?? '';

    Widget wrapInAppLayout(Widget child) => AppLayout(
      userName: name,
      userEmail: email,
      selectedSection: _showBudgetScreen
          ? 'Budgets'
          : _showAnalyticsScreen
          ? 'Reports'
          : _showAccountSettings
          ? 'Settings'
          : _showManageCategories
          ? 'Settings'
          : _showManagePaymentTypes
          ? 'Settings'
          : _showAllTransactions
          ? 'Transactions'
          : _showRepaymentsScreen
          ? 'Repayments'
          : _selectedSection,
      onSectionSelected: (section) {
        Navigator.of(context).maybePop();
        _selectSection(section);
      },
      onLogout: _isLoggingOut ? () {} : _logout,
      onToggleTheme: widget.onToggleTheme,
      child: child,
    );

    return PopScope<void>(
      canPop: !_hasInAppBackTarget,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasInAppBackTarget) _handleSystemBack();
      },
      child: AppLayout(
        userName: name,
        userEmail: email,
        selectedSection: _showBudgetScreen
            ? 'Budgets'
            : _showAnalyticsScreen
            ? 'Reports'
            : _showAccountSettings
            ? 'Settings'
            : _showManageCategories
            ? 'Settings'
            : _showManagePaymentTypes
            ? 'Settings'
            : _showAllTransactions
            ? 'Transactions'
            : _showRepaymentsScreen
            ? 'Repayments'
            : _selectedSection,
        onSectionSelected: _selectSection,
        onLogout: _isLoggingOut ? () {} : _logout,
        onToggleTheme: widget.onToggleTheme,
        child: _openedAccount != null
            ? _showManagePaymentTypes
                  ? ManagePaymentTypesScreen(
                      accountId: _openedAccount!.id,
                      accountName: _openedAccount!.name,
                      onBack: () =>
                          setState(() => _showManagePaymentTypes = false),
                    )
                  : _showManageCategories
                  ? ManageCategoriesScreen(
                      accountId: _openedAccount!.id,
                      accountName: _openedAccount!.name,
                      onBack: () =>
                          setState(() => _showManageCategories = false),
                    )
                  : _showAccountSettings
                  ? AccountSettingsScreen(
                      account: _openedAccount!,
                      onBack: () =>
                          setState(() => _showAccountSettings = false),
                      onNavigate: (section) {
                        if (section == 'Account Categories') {
                          setState(() {
                            _showManageCategories = true;
                            _showManagePaymentTypes = false;
                          });
                        } else if (section == 'Account Payment Types') {
                          setState(() {
                            _showManagePaymentTypes = true;
                            _showManageCategories = false;
                          });
                        } else {
                          _selectSection(section);
                        }
                      },
                    )
                  : _showBudgetScreen
                  ? BudgetScreen(
                      account: _openedAccount!,
                      onBack: () => setState(() => _showBudgetScreen = false),
                      appLayoutBuilder: wrapInAppLayout,
                    )
                  : _showAnalyticsScreen
                  ? AnalyticsScreen(
                      account: _openedAccount!,
                      onBack: () =>
                          setState(() => _showAnalyticsScreen = false),
                      appLayoutBuilder: wrapInAppLayout,
                    )
                  : _showAllTransactions
                  ? AllTransactionsScreen(
                      account: _openedAccount!,
                      onBack: () =>
                          setState(() => _showAllTransactions = false),
                      appLayoutBuilder: wrapInAppLayout,
                    )
                  : _openedAccount!.type == 'CREDIT_CARD'
                  ? CreditCardDetailsScreen(
                      account: _openedAccount!,
                      onBack: () => setState(() {
                        _openedAccount = null;
                        _showAllTransactions = false;
                        _showBudgetScreen = false;
                      }),
                      onNavigate: _selectSection,
                      appLayoutBuilder: wrapInAppLayout,
                    )
                  : AccountDetailsScreen(
                      account: _openedAccount!,
                      onBack: () => setState(() {
                        _openedAccount = null;
                        _showAllTransactions = false;
                        _showBudgetScreen = false;
                      }),
                      onNavigate: (section) {
                        if (section == 'Settings') {
                          setState(() => _showAccountSettings = true);
                        } else if (section == 'Account Categories') {
                          setState(() => _showManageCategories = true);
                        } else if (section == 'Account Payment Types') {
                          setState(() => _showManagePaymentTypes = true);
                        } else {
                          _selectSection(section);
                        }
                      },
                      appLayoutBuilder: wrapInAppLayout,
                    )
            : _showRepaymentsScreen
            ? RepaymentsScreen(onBack: () => _selectSection('Dashboard'))
            : _selectedSection == 'Dashboard'
            ? DashboardScreen(
                userName: name,
                onNavigate: _selectSection,
                onAccountSelected: _openAccount,
              )
            : _selectedSection == 'Accounts'
            ? AccountsScreen(
                onAccountSelected: _openAccount,
                onBack: () => _selectSection('Dashboard'),
              )
            : _ComingSoonSection(
                title: _selectedSection,
                onBackToDashboard: () => _selectSection('Dashboard'),
              ),
      ),
    );
  }
}

class _ComingSoonSection extends StatelessWidget {
  const _ComingSoonSection({
    required this.title,
    required this.onBackToDashboard,
  });

  final String title;
  final VoidCallback onBackToDashboard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction_outlined,
              size: 44,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This section is coming soon.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onBackToDashboard,
              icon: const Icon(Icons.dashboard_outlined),
              label: const Text('Back to dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
