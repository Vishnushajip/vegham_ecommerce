import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/buttons/app_button.dart';
import 'package:vegham_ecommerce/core/widgets/inputs/app_text_field.dart';
import 'package:vegham_ecommerce/features/shop/staff/repositories/staff_repository.dart';
import 'package:vegham_ecommerce/features/shop/staff/shop_staff_view.dart';

import '../test_visual/fixtures.dart';

class RecordingStaff extends FakeStaff {
  final created = <Map<String, dynamic>>[];

  @override
  Future<CreatedStaffResult> createStaff(Map<String, dynamic> payload) async {
    created.add(payload);
    return CreatedStaffResult(
      staff: StaffMemberModel(
        uid: 'new',
        username: 'picker.malabar',
        email: 'picker.malabar@staff.vegham.app',
        name: payload['name'] as String,
        mobileNumber: '',
        staffRole: payload['staffRole'] as String,
        allowedPages: List<String>.from(payload['allowedPages'] as List),
        shopId: 'shop-a',
        accountStatus: 'ACTIVE',
        createdAt: '2026-12-23T00:00:00.000Z',
        updatedAt: '2026-12-23T00:00:00.000Z',
      ),
      generatedPassword: 'Generated#123',
    );
  }
}

Finder fieldLabelled(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(AppTextField)),
  matching: find.byType(EditableText),
);

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<RecordingStaff> pumpStaff(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = RecordingStaff();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...overridesFor(owner, authShop: shop),
        staffRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ShopStaffView()),
      ),
    ),
  );
  await settle(tester);
  return repo;
}

Future<void> tapPage(WidgetTester tester, String description) async {
  final target = find.text(description);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('existing custom roles are listed alongside presets', (
    tester,
  ) async {
    await pumpStaff(tester);
    expect(find.text('Delivery Supervisor'), findsWidgets);
    expect(find.text('Custom'), findsOneWidget);
    expect(find.text('Create custom role'), findsOneWidget);
  });

  testWidgets('owner creates a custom role from the selected pages', (
    tester,
  ) async {
    final repo = await pumpStaff(tester);

    await tester.tap(find.text('New role').first);
    await settle(tester);

    await tester.enterText(fieldLabelled('Full name'), 'Anu Joseph');
    await tester.enterText(fieldLabelled('New role name'), 'Order Picker');
    await tapPage(tester, 'Sales summary and store overview');
    await tapPage(tester, 'Customer purchases and order details');
    await tapPage(tester, 'Add, edit and restock products');

    await tester.ensureVisible(find.text('Create role and employee'));
    await tester.tap(find.text('Create role and employee'));
    await settle(tester);

    expect(repo.created, hasLength(1));
    expect(repo.created.single['staffRole'], 'Order Picker');
    expect(repo.created.single['allowedPages'], ['orders', 'products']);
    expect(find.text('Generated#123'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Done'));
    await settle(tester);
    expect(find.text('Order Picker'), findsWidgets);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('custom role names must be unique and pages are required', (
    tester,
  ) async {
    final repo = await pumpStaff(tester);

    await tester.tap(find.text('New role').first);
    await settle(tester);
    await tester.enterText(fieldLabelled('Full name'), 'Anu Joseph');
    await tester.enterText(fieldLabelled('New role name'), 'cashier');
    await tapPage(tester, 'Sales summary and store overview');

    await tester.ensureVisible(find.text('Create role and employee'));
    await tester.tap(find.text('Create role and employee'));
    await settle(tester);

    expect(
      find.text('This role already exists. Pick it from the list.'),
      findsOneWidget,
    );
    expect(find.text('Choose at least one page'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('changing pages of a preset role turns it into a custom role', (
    tester,
  ) async {
    await pumpStaff(tester);

    await tester.tap(find.text('Add employee').first);
    await settle(tester);
    expect(find.text('New role name'), findsNothing);

    await tapPage(tester, 'Sales reports and trends');
    expect(find.text('New role name'), findsOneWidget);
  });

  testWidgets('the role dialog lists only pages that exist in the app', (
    tester,
  ) async {
    await pumpStaff(tester);

    await tester.tap(find.text('Add employee').first);
    await settle(tester);

    expect(find.text('Sales reports and trends'), findsOneWidget);
    expect(find.text('Personal account settings'), findsNothing);
    expect(find.text('Store and account details'), findsNothing);
  });

  testWidgets('saving a preset role keeps its stored account access', (
    tester,
  ) async {
    final repo = await pumpStaff(tester);

    await tester.tap(find.text('Add employee').first);
    await settle(tester);
    await tester.enterText(fieldLabelled('Full name'), 'Anu Joseph');

    final submit = find.widgetWithText(AppButton, 'Add employee').last;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await settle(tester);

    expect(repo.created, hasLength(1));
    expect(repo.created.single['staffRole'], 'Shop Manager');
    expect(repo.created.single['allowedPages'], [
      'dashboard',
      'orders',
      'products',
      'customers',
      'analytics',
      'profile',
    ]);
    await tester.pump(const Duration(seconds: 4));
  });
}
