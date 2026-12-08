import 'package:expense_manager/screens/auth_screen.dart';
import 'package:expense_manager/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login validates required fields before making a request', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthScreen(onAuthenticated: (_) {}, onToggleTheme: () {}),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('user can switch from login to registration', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AuthScreen(onAuthenticated: (_) {}, onToggleTheme: () {}),
      ),
    );

    await tester.ensureVisible(find.text('Create one now'));
    await tester.tap(find.text('Create one now'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Create Account'), findsOneWidget);
    expect(find.byKey(const ValueKey('name-field')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('confirm-password-field')),
      findsOneWidget,
    );
  });
}
