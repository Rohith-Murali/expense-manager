import 'package:expense_manager/core/icons/app_icons.dart';
import 'package:expense_manager/core/icons/icon_color_picker.dart';
import 'package:expense_manager/core/icons/icon_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/theme/app_theme.dart';

void main() {
  test('legacy icon keys resolve to stable Lucide keys', () {
    expect(AppIcons.canonicalKey('badgeDollar'), 'badge-percent');
    expect(AppIcons.canonicalKey('shoppingBag'), 'shopping-bag');
    expect(AppIcons.canonicalKey('unknown-icon'), AppIcons.fallbackKey);
    expect(
      AppIcons.iconData('unknown-icon'),
      AppIcons.iconData(AppIcons.fallbackKey),
    );
  });

  test('defaults match common category and payment names', () {
    expect(AppIcons.defaultForCategory('Food & Dining'), 'utensils');
    expect(AppIcons.defaultForCategory('Others'), AppIcons.fallbackKey);
    expect(AppIcons.defaultForCategory('Salary', type: 'income'), 'wallet');
    expect(AppIcons.defaultForSubcategory('Electricity'), 'lightbulb');
    expect(AppIcons.defaultForPaymentType('UPI'), 'smartphone');
    expect(AppIcons.defaultForPaymentType('Bank Transfer'), 'landmark');
    expect(AppIcons.defaultForAccountType('CREDIT_CARD'), 'credit-card');
  });

  test('icon search includes group and keywords', () {
    expect(
      AppIcons.search('food').map((entry) => entry.key),
      contains('utensils'),
    );
    expect(
      AppIcons.search(
        'bank',
        group: 'Finance and money',
      ).map((entry) => entry.key),
      contains('landmark'),
    );
  });

  test('icon colors serialize as stable hex values', () {
    expect(iconColorToHex(AppTheme.chartViolet), '#8B5CF6');
  });

  testWidgets('color picker updates to the selected palette color', (
    tester,
  ) async {
    var selected = AppTheme.chartPalette.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IconColorPicker(
            label: 'Category color',
            color: selected,
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('#8B5CF6'));
    expect(selected, AppTheme.chartPalette[1]);
  });

  testWidgets('picker preserves the prior icon on cancel and selects a key', (
    tester,
  ) async {
    var icon = 'coffee';

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final selected = await showIconPicker(
                  context,
                  selectedIcon: icon,
                );
                if (selected != null) icon = selected;
              },
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(icon, 'coffee');

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search icons',
      ),
      'bank',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Landmark'));
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    expect(icon, 'landmark');
  });
}
