class AppConstants {
  AppConstants._();

  static const String staffLoginDomain = 'staff.vegham.app';
  static const String adminLoginDomain = 'vegham.demo';

  static const List<String> deliveryZones = [
    'Zone 1',
    'Zone 2',
    'Zone 3',
    'Zone 4',
    'Zone 5',
    'Zone 6',
  ];

  static const List<ProductUnitOption> productUnits = [
    ProductUnitOption(value: 'kg', label: 'Kilogram (kg)'),
    ProductUnitOption(value: 'gram', label: 'Gram (g)'),
    ProductUnitOption(value: 'litre', label: 'Litre (L)'),
    ProductUnitOption(value: 'ml', label: 'Millilitre (ml)'),
    ProductUnitOption(value: 'piece', label: 'Piece'),
    ProductUnitOption(value: 'pack', label: 'Pack'),
    ProductUnitOption(value: 'dozen', label: 'Dozen'),
  ];
}

class ProductUnitOption {
  const ProductUnitOption({required this.value, required this.label});

  final String value;
  final String label;
}

enum UserRole {
  admin('ADMIN'),
  shopOwner('SHOP_OWNER'),
  shopStaff('SHOP_STAFF');

  const UserRole(this.value);
  final String value;

  static UserRole fromValue(String? raw) {
    return switch (raw) {
      'ADMIN' => UserRole.admin,
      'SHOP_STAFF' => UserRole.shopStaff,
      _ => UserRole.shopOwner,
    };
  }
}

enum ShopApprovalStatus {
  pending('PENDING'),
  approved('APPROVED'),
  rejected('REJECTED');

  const ShopApprovalStatus(this.value);
  final String value;

  String get label => switch (this) {
    ShopApprovalStatus.pending => 'Pending',
    ShopApprovalStatus.approved => 'Approved',
    ShopApprovalStatus.rejected => 'Rejected',
  };

  static ShopApprovalStatus fromValue(String? raw) {
    return switch (raw) {
      'APPROVED' => ShopApprovalStatus.approved,
      'REJECTED' => ShopApprovalStatus.rejected,
      _ => ShopApprovalStatus.pending,
    };
  }
}
