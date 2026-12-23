import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/layouts/app_profile_menu.dart';

Future<List<String>> _pumpMenu(
  WidgetTester tester,
  Size size, {
  bool withSettings = true,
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
              name: 'Asha Menon',
              email: 'asha@example.test',
              roleLabel: 'Shop Owner',
              onLogout: () => events.add('logout'),
              onOpenSettings: withSettings
                  ? () => events.add('settings')
                  : null,
              onChangePassword: () => events.add('password'),
            ),
          ],
        ),
      ),
    ),
  );
  return events;
}

void main() {
  testWidgets('desktop profile menu opens Settings', (tester) async {
    final events = await _pumpMenu(tester, const Size(1280, 800));

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    expect(find.text('Sign Out'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(events, ['settings']);
  });

  testWidgets('mobile profile sheet opens Settings', (tester) async {
    final events = await _pumpMenu(tester, const Size(390, 844));

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(events, ['settings']);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('Settings is hidden without access', (tester) async {
    await _pumpMenu(tester, const Size(1280, 800), withSettings: false);

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    expect(find.text('Sign Out'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Change password'), findsOneWidget);
  });

  testWidgets('desktop profile menu offers Change password', (tester) async {
    final events = await _pumpMenu(tester, const Size(1280, 800));

    await tester.tap(find.text('Asha Menon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(events, ['password']);
  });

  testWidgets('mobile profile sheet offers Change password', (tester) async {
    final events = await _pumpMenu(
      tester,
      const Size(390, 844),
      withSettings: false,
    );

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsNothing);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(events, ['password']);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
