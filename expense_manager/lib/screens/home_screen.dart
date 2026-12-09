import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../widgets/app_layout.dart';
import 'dashboard_screen.dart';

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
  bool _isLoggingOut = false;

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
    setState(() => _selectedSection = section);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name'] as String? ?? 'there';
    final email = widget.user['email'] as String? ?? '';

    return AppLayout(
      userName: name,
      userEmail: email,
      selectedSection: _selectedSection,
      onSectionSelected: _selectSection,
      onLogout: _isLoggingOut ? () {} : _logout,
      onToggleTheme: widget.onToggleTheme,
      child: _selectedSection == 'Dashboard'
          ? DashboardScreen(userName: name, onNavigate: _selectSection)
          : _ComingSoonSection(
              title: _selectedSection,
              onBackToDashboard: () => _selectSection('Dashboard'),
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
