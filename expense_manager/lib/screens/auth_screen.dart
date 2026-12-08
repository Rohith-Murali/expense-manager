import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.onAuthenticated,
    required this.onToggleTheme,
    super.key,
  });

  final ValueChanged<Map<String, dynamic>> onAuthenticated;
  final VoidCallback onToggleTheme;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isRegistering = false;
  bool _isSubmitting = false;
  String? _serverError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Please provide a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (_isRegistering && value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    if (value.length > 128) return 'Password must not exceed 128 characters';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    try {
      final user = _isRegistering
          ? await AuthService.instance.register(
              _nameController.text,
              _emailController.text,
              _passwordController.text,
            )
          : await AuthService.instance.login(
              _emailController.text,
              _passwordController.text,
            );
      if (mounted) widget.onAuthenticated(user);
    } on AuthException catch (error) {
      if (mounted) setState(() => _serverError = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _serverError = 'Unable to save your session: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _switchMode() {
    setState(() {
      _isRegistering = !_isRegistering;
      _serverError = null;
      _formKey.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundEnd = isDark
        ? const Color(0xFF111827)
        : const Color(0xFFF0FDFA);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [theme.scaffoldBackgroundColor, backgroundEnd],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 8,
                right: 12,
                child: IconButton(
                  tooltip: isDark
                      ? 'Switch to light mode'
                      : 'Switch to dark mode',
                  onPressed: widget.onToggleTheme,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: AppTheme.primaryDark,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Expense Manager',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppTheme.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isRegistering
                              ? 'Start managing your expenses today'
                              : 'Manage your finances with ease',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Card(
                          elevation: isDark ? 4 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    _isRegistering
                                        ? 'Create Account'
                                        : 'Welcome Back',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  if (_serverError != null) ...[
                                    _ErrorBanner(message: _serverError!),
                                    const SizedBox(height: 16),
                                  ],
                                  if (_isRegistering) ...[
                                    TextFormField(
                                      key: const ValueKey('name-field'),
                                      controller: _nameController,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      autofillHints: const [AutofillHints.name],
                                      decoration: const InputDecoration(
                                        labelText: 'Full Name',
                                      ),
                                      validator: (value) {
                                        final name = value?.trim() ?? '';
                                        if (name.isEmpty) {
                                          return 'Name is required';
                                        }
                                        if (name.length < 2) {
                                          return 'Name must be at least 2 characters long';
                                        }
                                        if (name.length > 100) {
                                          return 'Name must not exceed 100 characters';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  TextFormField(
                                    key: const ValueKey('email-field'),
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    autofillHints: const [AutofillHints.email],
                                    autocorrect: false,
                                    decoration: const InputDecoration(
                                      labelText: 'Email Address',
                                      hintText: 'you@example.com',
                                    ),
                                    validator: _validateEmail,
                                    onChanged: (_) {
                                      if (_serverError != null) {
                                        setState(() => _serverError = null);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    key: const ValueKey('password-field'),
                                    controller: _passwordController,
                                    obscureText: true,
                                    autofillHints: [
                                      _isRegistering
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Password',
                                    ),
                                    validator: _validatePassword,
                                    onChanged: (_) {
                                      if (_serverError != null) {
                                        setState(() => _serverError = null);
                                      }
                                    },
                                  ),
                                  if (_isRegistering) ...[
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      key: const ValueKey(
                                        'confirm-password-field',
                                      ),
                                      controller: _confirmPasswordController,
                                      obscureText: true,
                                      autofillHints: const [
                                        AutofillHints.newPassword,
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Confirm Password',
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please confirm your password';
                                        }
                                        if (value != _passwordController.text) {
                                          return 'Passwords do not match';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                  const SizedBox(height: 22),
                                  FilledButton(
                                    onPressed: _isSubmitting ? null : _submit,
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _isRegistering
                                                ? 'Create Account'
                                                : 'Login',
                                          ),
                                  ),
                                  const SizedBox(height: 16),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        _isRegistering
                                            ? 'Already have an account? '
                                            : "Don't have an account? ",
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      TextButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : _switchMode,
                                        style: TextButton.styleFrom(
                                          minimumSize: Size.zero,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          _isRegistering
                                              ? 'Login here'
                                              : 'Create one now',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          '© 2024 Expense Manager. All rights reserved.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3B2028) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isDark ? const Color(0xFFFDA4AF) : const Color(0xFFB91C1C),
          fontSize: 13,
        ),
      ),
    );
  }
}
