import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../admin/shops/repositories/shop_repository.dart';
import '../../../auth/viewmodels/auth_viewmodel.dart';
import '../../../shared/models/domain_models.dart';

class ShopDetailsController {
  ShopDetailsController(this._ref);

  final Ref _ref;

  Future<String?> save(ShopModel shop, Map<String, dynamic> edits) async {
    final auth = _ref.read(authProvider.notifier);
    auth.setShop(shop.applyEdits(edits));
    try {
      final updated = await _ref
          .read(shopRepositoryProvider)
          .updateShop(shop.id, edits);
      auth.setShop(updated);
      return null;
    } catch (e) {
      auth.setShop(shop);
      return AppException.describe(e);
    }
  }
}

final shopDetailsControllerProvider = Provider<ShopDetailsController>(
  (ref) => ShopDetailsController(ref),
);
