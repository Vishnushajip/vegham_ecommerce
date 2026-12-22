import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/validators/app_validators.dart';
import 'package:vegham_ecommerce/core/widgets/buttons/app_button.dart';
import 'package:vegham_ecommerce/core/widgets/loaders/app_loading.dart';
import 'package:vegham_ecommerce/core/widgets/states/app_states.dart';
import 'package:vegham_ecommerce/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:vegham_ecommerce/core/widgets/loaders/app_logo_reveal.dart';
import 'package:vegham_ecommerce/features/auth/views/login_view.dart';
import 'package:vegham_ecommerce/features/auth/views/register_owner_view.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(isInitializing: false);
}

void main() {
  logoRevealTests();

  group('AppValidators', () {
    test('validates emails properly', () {
      expect(AppValidators.email(''), isNotNull);
      expect(AppValidators.email('bad-email'), isNotNull);
      expect(AppValidators.email('admin@vegham.demo'), isNull);
    });

    test('validates phone numbers', () {
      expect(AppValidators.phone('12345'), isNotNull);
      expect(AppValidators.phone('+919876543210'), isNull);
    });

    test('validates selling and offer prices', () {
      expect(AppValidators.positivePrice('0'), isNotNull);
      expect(AppValidators.positivePrice('120.5'), isNull);
      expect(AppValidators.offerPrice('150', '100'), isNotNull);
      expect(AppValidators.offerPrice('80', '100'), isNull);
      expect(AppValidators.offerPrice('', '100'), isNull);
    });

    test('validates non-negative quantities', () {
      expect(AppValidators.nonNegativeQuantity('-1'), isNotNull);
      expect(AppValidators.nonNegativeQuantity('0'), isNull);
      expect(AppValidators.nonNegativeQuantity('12.5'), isNull);
    });
  });

  group('Domain Models', () {
    test('parses ShopModel and checks canManageProducts', () {
      final shop = ShopModel.fromJson({
        'id': 's1',
        'ownerId': 'u1',
        'ownerName': 'Arjun',
        'shopName': 'FreshMart',
        'mobileNumber': '+919876543210',
        'email': 'a@b.com',
        'categoryId': 'groceries',
        'address': '14 MG Road',
        'deliveryZone': 'Zone 1',
        'latitude': 9.96,
        'longitude': 76.28,
        'approvalStatus': 'APPROVED',
        'isActive': true,
        'createdAt': '2026-12-20T00:00:00.000Z',
        'updatedAt': '2026-12-20T00:00:00.000Z',
      });
      expect(shop.canManageProducts, isTrue);
    });

    test('marks zero-quantity product as out of stock', () {
      final product = ProductModel.fromJson({
        'id': 'p1',
        'shopId': 's1',
        'name': 'Rice',
        'categoryId': 'groceries',
        'sellingPrice': 100,
        'offerPrice': 85,
        'unit': 'kg',
        'availableQuantity': 0,
        'description': 'Basmati rice',
        'isAvailable': true,
        'createdAt': '2026-12-20T00:00:00.000Z',
        'updatedAt': '2026-12-20T00:00:00.000Z',
      });
      expect(product.isOutOfStock, isTrue);
      expect(product.hasOffer, isTrue);
    });
  });

  group('Reusable Widgets', () {
    testWidgets('renders AppLoading and AppEmpty cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Column(
              children: [
                AppLoading(label: 'Loading...'),
                AppEmpty(title: 'Empty', message: 'Nothing here'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Loading...'), findsOneWidget);
      expect(find.text('Empty'), findsOneWidget);
    });

    testWidgets('AppButton shows label and reacts to tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: AppButton(label: 'Submit', onPressed: () => tapped = true),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Submit'));
      expect(tapped, isTrue);
    });
  });

  group('Responsive Auth Views QA', () {
    for (final width in [320.0, 390.0, 768.0, 1024.0, 1280.0, 1920.0]) {
      testWidgets('LoginView renders cleanly at ${width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
            child: MaterialApp(theme: AppTheme.light, home: const LoginView()),
          ),
        );
        await tester.pump();

        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('RegisterOwnerView renders cleanly at ${width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const RegisterOwnerView(),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Shop Owner Sign Up'), findsOneWidget);
        expect(find.text('Create Account'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('LoginView validates empty submission', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
          child: MaterialApp(theme: AppTheme.light, home: const LoginView()),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(find.text('Username or email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('RegisterOwnerView validates empty submission', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterOwnerView(),
          ),
        ),
      );
      await tester.tap(find.text('Create Account'));
      await tester.pump();

      expect(find.text('Name is required'), findsOneWidget);
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Mobile number is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });
  });
}

class _RevealHarness extends StatefulWidget {
  const _RevealHarness();

  @override
  State<_RevealHarness> createState() => _RevealHarnessState();
}

class _RevealHarnessState extends State<_RevealHarness> {
  bool ready = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Column(
        children: [
          TextButton(
            onPressed: () => setState(() => ready = true),
            child: const Text('mark ready'),
          ),
          Expanded(
            child: AppLogoReveal(
              isReady: ready,
              child: const Text('app content'),
            ),
          ),
        ],
      ),
    );
  }
}

void logoRevealTests() {
  testWidgets('AppLogoReveal holds the app until ready, then opens', (
    tester,
  ) async {
    await tester.pumpWidget(const _RevealHarness());
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('app content'), findsNothing);

    await tester.tap(find.text('mark ready'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('app content'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('app content'), findsOneWidget);
  });
}
