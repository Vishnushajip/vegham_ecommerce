import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/constants/app_constants.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shop/shop_owner_shell.dart';

import '../test_visual/fixtures.dart';

const _storeKeeper = AppUser(
  uid: 'staff-1',
  email: 'stock.malabar@staff.vegham.app',
  name: 'Anwar Sadath',
  mobileNumber: '',
  role: UserRole.shopStaff,
  username: 'stock.malabar',
  shopId: 'shop-a',
  staffRole: 'Store Keeper',
  allowedPages: [ShopPage.dashboard, ShopPage.products],
);

Future<void> _pumpShell(WidgetTester tester, AppUser user) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overridesFor(user, authShop: shop),
      child: MaterialApp(
        theme: AppTheme.light,
        home: const ShopOwnerShell(
          location: '/shop/products',
          child: SizedBox.shrink(),
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('staff see their username and can change their password', (
    tester,
  ) async {
    await _pumpShell(tester, _storeKeeper);

    await tester.tap(find.text('Anwar Sadath').last);
    await tester.pumpAndSettle();

    expect(find.text('stock.malabar'), findsOneWidget);
    expect(find.text('stock.malabar@staff.vegham.app'), findsNothing);
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Edit shop details'), findsNothing);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('owners see their email and can edit shop details', (
    tester,
  ) async {
    await _pumpShell(tester, owner);

    await tester.tap(find.text(owner.name).last);
    await tester.pumpAndSettle();

    expect(find.text(owner.email), findsOneWidget);
    expect(find.text(shop.address), findsOneWidget);
    expect(find.text('Edit shop details'), findsOneWidget);
    expect(find.text('Change password'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('the sidebar no longer lists Settings or Profile', (
    tester,
  ) async {
    await _pumpShell(tester, owner);

    expect(find.text('Settings'), findsNothing);
    expect(find.text('Profile'), findsNothing);
    expect(find.text('Products'), findsWidgets);
  });
}
