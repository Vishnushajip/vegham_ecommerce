import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/buttons/app_button.dart';
import 'package:vegham_ecommerce/core/widgets/inputs/app_text_field.dart';
import 'package:vegham_ecommerce/features/shop/staff/repositories/staff_repository.dart';
import 'package:vegham_ecommerce/features/shop/staff/shop_staff_view.dart';

import '../test_visual/fixtures.dart';

class _CreatingStaff extends FakeStaff {
  @override
  Future<CreatedStaffResult> createStaff(Map<String, dynamic> payload) async {
    return CreatedStaffResult(
      staff: StaffMemberModel(
        uid: 'cashier-new',
        username: 'cashier.new',
        email: 'cashier.new@staff.vegham.app',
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

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Done closes only the login dialog inside a shell navigator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overridesFor(owner, authShop: shop),
          staffRepositoryProvider.overrideWithValue(_CreatingStaff()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: ShopStaffView()),
            ),
          ),
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Add employee').first);
    await _settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.ancestor(
          of: find.text('Full name'),
          matching: find.byType(AppTextField),
        ),
        matching: find.byType(EditableText),
      ),
      'Anu Thomas',
    );
    await tester.ensureVisible(find.text('Add employee').last);
    await tester.tap(find.text('Add employee').last);
    await _settle(tester);
    expect(find.text('Login created'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Done'));
    await _settle(tester);

    expect(find.text('Login created'), findsNothing);
    expect(find.text('Staff & roles'), findsOneWidget);
    expect(find.text('Anu Thomas'), findsWidgets);
    await tester.pump(const Duration(seconds: 4));
  });
}
