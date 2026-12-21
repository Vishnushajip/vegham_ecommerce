import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/viewmodels/auth_viewmodel.dart';
import 'dashboard/shop_status_view.dart';
import 'products/views/shop_products_view.dart';
import 'registration/shop_registration_view.dart';

class ShopOwnerShell extends ConsumerWidget {
  const ShopOwnerShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(authProvider).shop;
    if (shop == null) {
      return const ShopRegistrationView();
    }
    if (!shop.canManageProducts) {
      return ShopStatusView(shop: shop);
    }
    return ShopProductsView(shop: shop);
  }
}
