import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/validators/app_validators.dart';
import 'package:vegham_ecommerce/core/widgets/inputs/app_text_field.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/features/auth/widgets/change_password_dialog.dart';
import 'package:vegham_ecommerce/features/shop/shop_owner_shell.dart';

import '../test_visual/fixtures.dart';

class _PasswordAuth extends FakeAuth {
  _PasswordAuth(this.result) : super(owner, shop);

  final String? result;
  final calls = <(String, String)>[];

  @override
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add((currentPassword, newPassword));
    return result;
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(AppPasswordField),
  ),
  matching: find.byType(EditableText),
);

Future<void> _openDialog(WidgetTester tester, _PasswordAuth auth) async {
  tester.view.physicalSize = const Size(1024, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(() => auth)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ChangePasswordDialog.show(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await _settle(tester);
}

Future<void> _fill(
  WidgetTester tester, {
  required String current,
  required String next,
  required String confirm,
}) async {
  await tester.enterText(_field('Current password'), current);
  await tester.enterText(_field('New password'), next);
  await tester.enterText(_field('Confirm new password'), confirm);
  await tester.tap(find.text('Update password'));
  await _settle(tester);
}

void main() {
  group('AppValidators.newPassword', () {
    test('requires a value', () {
      expect(AppValidators.newPassword(''), 'New password is required');
      expect(AppValidators.newPassword(null), 'New password is required');
    });

    test('matches the backend password policy', () {
      for (final weak in [
        'Short#1a',
        'nouppercase#123',
        'NOLOWERCASE#123',
        'NoDigitsHere#',
        'NoSymbols12345',
        'A1#${'a' * 62}',
      ]) {
        expect(AppValidators.newPassword(weak), isNotNull, reason: weak);
      }
      expect(AppValidators.newPassword('Strong#Pass12'), isNull);
      expect(AppValidators.newPassword('A1#${'a' * 61}'), isNull);
    });
  });

  testWidgets('change password form validates before submitting', (
    tester,
  ) async {
    final auth = _PasswordAuth(null);
    await _openDialog(tester, auth);

    await tester.tap(find.text('Update password'));
    await _settle(tester);
    expect(find.text('Current password is required'), findsOneWidget);
    expect(find.text('New password is required'), findsOneWidget);
    expect(find.text('Password confirmation is required'), findsOneWidget);

    await _fill(
      tester,
      current: 'Current#Pass1',
      next: 'weakpass',
      confirm: 'weakpass',
    );
    expect(
      find.textContaining('Use 10-64 characters with upper and lower case'),
      findsOneWidget,
    );

    await _fill(
      tester,
      current: 'Current#Pass1',
      next: 'Current#Pass1',
      confirm: 'Current#Pass1',
    );
    expect(
      find.text('Choose a password different from your current one'),
      findsOneWidget,
    );

    await _fill(
      tester,
      current: 'Current#Pass1',
      next: 'Fresh#Pass2026',
      confirm: 'Fresh#Pass2027',
    );
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('a rejected current password keeps the dialog open', (
    tester,
  ) async {
    final auth = _PasswordAuth('Your current password is incorrect.');
    await _openDialog(tester, auth);

    await _fill(
      tester,
      current: 'Wrong#Pass1',
      next: 'Fresh#Pass2026',
      confirm: 'Fresh#Pass2026',
    );

    expect(auth.calls, [('Wrong#Pass1', 'Fresh#Pass2026')]);
    expect(find.text('Your current password is incorrect.'), findsOneWidget);
    expect(find.text('Update password'), findsOneWidget);
  });

  testWidgets('a successful change closes the dialog and confirms it', (
    tester,
  ) async {
    final auth = _PasswordAuth(null);
    await _openDialog(tester, auth);

    await _fill(
      tester,
      current: 'Current#Pass1',
      next: 'Fresh#Pass2026',
      confirm: 'Fresh#Pass2026',
    );

    expect(auth.calls, [('Current#Pass1', 'Fresh#Pass2026')]);
    expect(find.text('Update password'), findsNothing);
    expect(
      find.text('Password updated. Other devices have been signed out.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('the account panel offers the change password dialog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overridesFor(owner, authShop: shop),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ShopOwnerShell(
            location: '/shop',
            child: SizedBox.shrink(),
          ),
        ),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('MR'));
    await _settle(tester);
    await tester.tap(find.text('Change password'));
    await _settle(tester);
    expect(find.text('Current password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
