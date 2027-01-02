import 'package:expense_manager/widgets/app_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final width in [400.0, 1000.0]) {
    testWidgets('app layout starts below the status bar at $width px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(top: 24)),
            child: AppLayout(
              userName: 'Test User',
              userEmail: 'test@example.com',
              selectedSection: 'Dashboard',
              onSectionSelected: (_) {},
              onLogout: () {},
              onToggleTheme: () {},
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      expect(
        tester.getTopLeft(find.byKey(const ValueKey('app-topbar'))).dy,
        24,
      );
    });
  }
}
