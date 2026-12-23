import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/buttons/app_button.dart';
import 'package:vegham_ecommerce/core/widgets/layouts/app_profile_menu.dart';

const _profile = AppProfileInfo(
  name: 'Asha Menon',
  email: 'asha@example.test',
  roleLabel: 'Shop Owner',
  phone: '9876543210',
);

const _shop = AppProfileShopInfo(
  name: 'Malabar Fresh',
  address: '12 Beach Road, Kozhikode',
  phone: '9876500000',
  email: 'hello@malabar.test',
  zone: 'Kozhikode',
);

Future<List<String>> _pumpMenu(
  WidgetTester tester,
  Size size, {
  bool withShopEditing = true,
  bool withPasswordChange = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final events = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        appBar: AppBar(
          actions: [
            AppProfileMenuButton(
              profile: _profile,
              shop: _shop,
              compact: size.width < 600,
              onLogout: () => events.add('logout'),
              onEditShop: withShopEditing ? () => events.add('shop') : null,
              onChangePassword: withPasswordChange
                  ? () => events.add('password')
                  : null,
            ),
          ],
        ),
      ),
    ),
  );
  return events;
}

void main() {
  testWidgets('desktop panel shows the account and shop details', (
    tester,
  ) async {
    await _pumpMenu(tester, const Size(1280, 800));

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();

    expect(find.text('asha@example.test'), findsOneWidget);
    expect(find.text('9876543210'), findsOneWidget);
    expect(find.text('Malabar Fresh'), findsOneWidget);
    expect(find.text('12 Beach Road, Kozhikode'), findsOneWidget);
    expect(find.text('hello@malabar.test'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('editing shop details closes the panel first', (tester) async {
    final events = await _pumpMenu(tester, const Size(1280, 800));

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit shop details'));
    await tester.pumpAndSettle();

    expect(events, ['shop']);
    expect(find.text('12 Beach Road, Kozhikode'), findsNothing);
  });

  testWidgets('shop editing is hidden without permission', (tester) async {
    await _pumpMenu(tester, const Size(1280, 800), withShopEditing: false);

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();

    expect(find.text('Malabar Fresh'), findsOneWidget);
    expect(find.text('Edit shop details'), findsNothing);
  });

  testWidgets('sign out asks for confirmation', (tester) async {
    final events = await _pumpMenu(tester, const Size(1280, 800));

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out of Vegham?'), findsOneWidget);
    expect(events, isEmpty);

    await tester.tap(find.text('Stay signed in'));
    await tester.pumpAndSettle();
    expect(events, isEmpty);
    expect(find.text('Sign out of Vegham?'), findsNothing);

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(events, ['logout']);
  });

  testWidgets('mobile sheet offers Change password', (tester) async {
    final events = await _pumpMenu(tester, const Size(390, 844));

    await tester.tap(find.text('AM'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(events, ['password']);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('Change password is hidden when not offered', (tester) async {
    await _pumpMenu(tester, const Size(390, 844), withPasswordChange: false);

    await tester.tap(find.text('AM'));
    await tester.pumpAndSettle();
    expect(find.text('Change password'), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);
  });
}
