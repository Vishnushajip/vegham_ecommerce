import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/inputs/app_text_field.dart';
import 'package:vegham_ecommerce/core/widgets/loaders/app_splash.dart';
import 'package:vegham_ecommerce/features/admin/dashboard/admin_dashboard_view.dart';
import 'package:vegham_ecommerce/features/admin/shell/admin_shell.dart';
import 'package:vegham_ecommerce/features/admin/shops/views/admin_shop_products_view.dart';
import 'package:vegham_ecommerce/features/admin/shops/views/admin_shops_view.dart';
import 'package:vegham_ecommerce/features/auth/views/login_view.dart';
import 'package:vegham_ecommerce/features/auth/views/register_owner_view.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';
import 'package:vegham_ecommerce/features/shared/views/roles_access_view.dart';
import 'package:vegham_ecommerce/features/shared/views/settings_view.dart';
import 'package:vegham_ecommerce/features/shop/analytics/shop_analytics_view.dart';
import 'package:vegham_ecommerce/features/shop/customers/shop_customers_view.dart';
import 'package:vegham_ecommerce/features/shop/dashboard/shop_dashboard_view.dart';
import 'package:vegham_ecommerce/features/shop/dashboard/shop_owner_profile_view.dart';
import 'package:vegham_ecommerce/features/shop/dashboard/shop_status_view.dart';
import 'package:vegham_ecommerce/features/shop/orders/shop_orders_view.dart';
import 'package:vegham_ecommerce/features/shop/products/views/product_form_page.dart';
import 'package:vegham_ecommerce/features/shop/products/views/shop_products_view.dart';
import 'package:vegham_ecommerce/features/shop/registration/shop_registration_view.dart';
import 'package:vegham_ecommerce/features/shop/shop_owner_shell.dart';
import 'package:vegham_ecommerce/features/shop/staff/shop_staff_view.dart';

import 'fixtures.dart';

class Screen {
  const Screen(
    this.name,
    this.build, {
    this.user,
    this.authShop,
    this.interact,
  });

  final String name;
  final Future<void> Function(WidgetTester tester)? interact;
  final Widget Function() build;
  final AppUser? user;
  final ShopModel? authShop;
}

Widget adminPage(String location, Widget child) =>
    AdminShell(location: location, child: child);

Widget shopPage(String location, Widget child) =>
    ShopOwnerShell(location: location, child: child);

final screens = <Screen>[
  Screen(
    'splash',
    () => const AppSplashView(),
    interact: (tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 160));
      }
    },
  ),
  Screen('auth_login', () => const LoginView(isAdminPortal: false)),
  Screen('auth_admin_login', () => const LoginView(isAdminPortal: true)),
  Screen('auth_register', () => const RegisterOwnerView()),
  Screen(
    'admin_dashboard',
    () => adminPage('/admin', AdminDashboardView(onViewShops: () {})),
    user: admin,
  ),
  Screen(
    'admin_shops',
    () => adminPage('/admin/shops', const AdminShopsView()),
    user: admin,
  ),
  Screen(
    'admin_shop_form',
    () => adminPage('/admin/shops', const AdminShopsView()),
    user: admin,
    interact: (tester) async {
      await tester.tap(find.text('Add shop').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    },
  ),
  Screen(
    'admin_shop_reject',
    () => adminPage('/admin/shops', const AdminShopsView()),
    user: admin,
    interact: (tester) async {
      await tester.tap(find.byIcon(Icons.close_rounded).at(1));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    },
  ),
  Screen(
    'admin_shop_products',
    () => adminPage(
      '/admin/shops/shop-a/products',
      AdminShopProductsView(shopId: 'shop-a', shop: shop, embedded: true),
    ),
    user: admin,
  ),
  Screen(
    'admin_roles',
    () => adminPage('/admin/roles', const RolesAccessView()),
    user: admin,
  ),
  Screen(
    'admin_settings',
    () => adminPage('/admin/settings', const SettingsView(isAdmin: true)),
    user: admin,
  ),
  Screen(
    'shop_dashboard',
    () => shopPage('/shop', ShopDashboardView(shop: shop)),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_products',
    () => shopPage('/shop/products', ShopProductsView(shop: shop)),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_product_form',
    () => shopPage('/shop/products/new', const ProductFormPage()),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_purchases',
    () => shopPage('/shop/purchases', const ShopOrdersView()),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_purchase_detail',
    () => shopPage('/shop/purchases', const ShopOrdersView()),
    user: owner,
    authShop: shop,
    interact: (tester) async {
      await tester.tap(find.textContaining('Faisal Rahman').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    },
  ),
  Screen(
    'shop_customers',
    () => shopPage('/shop/customers', const ShopCustomersView()),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_customer_history',
    () => shopPage('/shop/customers', const ShopCustomersView()),
    user: owner,
    authShop: shop,
    interact: (tester) async {
      await tester.tap(find.text('Faisal Rahman').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    },
  ),
  Screen(
    'shop_analytics',
    () => shopPage('/shop/analytics', const ShopAnalyticsView()),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_staff',
    () => shopPage('/shop/staff', const ShopStaffView()),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_staff_role_dialog',
    () => shopPage('/shop/staff', const ShopStaffView()),
    user: owner,
    authShop: shop,
    interact: (tester) async {
      await tester.tap(find.text('New role').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.enterText(
        find.descendant(
          of: find.ancestor(
            of: find.text('New role name'),
            matching: find.byType(AppTextField),
          ),
          matching: find.byType(EditableText),
        ),
        'Delivery Supervisor',
      );
      for (final description in [
        'Customer purchases and order details',
        'Customer list and purchase history',
      ]) {
        final tile = find.text(description);
        await tester.ensureVisible(tile);
        await tester.pump();
        await tester.tap(tile);
      }
      await tester.pump(const Duration(milliseconds: 300));
    },
  ),
  Screen(
    'shop_profile',
    () => shopPage('/shop/profile', ShopOwnerProfileView(shop: shop)),
    user: owner,
    authShop: shop,
  ),
  Screen(
    'shop_settings',
    () => shopPage('/shop/settings', const SettingsView(isAdmin: false)),
    user: owner,
    authShop: shop,
  ),
  Screen('shop_registration', () => const ShopRegistrationView(), user: owner),
  Screen(
    'status_pending',
    () => ShopStatusView(shop: shops[1]),
    user: owner,
    authShop: shops[1],
  ),
  Screen(
    'status_rejected',
    () => ShopStatusView(shop: shops[3]),
    user: owner,
    authShop: shops[3],
  ),
];

const widths = [390.0, 768.0, 1366.0, 1920.0];

void main() {
  final only = Platform.environment['SCREENS']?.split(',');
  final tall = Platform.environment['TALL'] == '1';

  setUpAll(loadVisualFonts);

  for (final screen in screens) {
    if (only != null && !only.contains(screen.name)) continue;
    for (final width in widths) {
      testWidgets('${screen.name} @ ${width.toInt()}', (tester) async {
        final height = tall
            ? 2400.0
            : (width < 600 ? 844.0 : (width < 1024 ? 1024.0 : 900.0));
        debugDisableShadows = false;
        tester.view.physicalSize = Size(width, height);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: overridesFor(screen.user, authShop: screen.authShop),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              home: screen.build(),
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        if (screen.interact != null) await screen.interact!(tester);
        debugDisableShadows = true;
        final error = tester.takeException();
        expect(error, isNull, reason: '${screen.name} threw $error');
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'out/${screen.name}_${width.toInt()}${tall ? '_tall' : ''}.png',
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
