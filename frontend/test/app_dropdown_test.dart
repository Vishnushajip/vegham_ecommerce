import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/dropdowns/app_dropdown.dart';

const _zones = [
  AppDropdownItem(value: 'z1', label: 'Zone 1'),
  AppDropdownItem(value: 'z2', label: 'Zone 2'),
  AppDropdownItem(value: 'z3', label: 'Zone 3'),
];

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<List<String?>> _pumpDropdown(
  WidgetTester tester, {
  String? value,
  bool searchable = false,
  bool allowClear = false,
  Alignment alignment = Alignment.topLeft,
}) async {
  final changes = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: alignment,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: 260,
              child: AppDropdown<String>(
                label: 'Delivery zone',
                items: _zones,
                value: value,
                searchable: searchable,
                allowClear: allowClear,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return changes;
}

Rect _fieldRect(WidgetTester tester) =>
    tester.getRect(find.byType(InkWell).first);

void main() {
  group('AppDropdown on desktop', () {
    testWidgets('opens an anchored menu under the field and selects', (
      tester,
    ) async {
      _setSize(tester, const Size(1280, 800));
      final changes = await _pumpDropdown(tester, value: 'z1');
      final field = _fieldRect(tester);

      await tester.tap(find.text('Zone 1'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      final option = tester.getRect(find.text('Zone 2'));
      expect(option.top, greaterThan(field.bottom));
      expect(option.left, greaterThanOrEqualTo(field.left));

      await tester.tap(find.text('Zone 2'));
      await tester.pumpAndSettle();
      expect(changes, ['z2']);
      expect(find.text('Zone 3'), findsNothing);
    });

    testWidgets('opens above the field when there is no room below', (
      tester,
    ) async {
      _setSize(tester, const Size(1280, 800));
      await _pumpDropdown(tester, alignment: Alignment.bottomLeft);
      final field = _fieldRect(tester);

      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Zone 3')).bottom, lessThan(field.top));
    });

    testWidgets('is keyboard accessible', (tester) async {
      _setSize(tester, const Size(1280, 800));
      final changes = await _pumpDropdown(tester, value: 'z1');

      await tester.tap(find.text('Zone 1'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(changes, ['z2']);

      await tester.tap(find.text('Zone 1'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Zone 2'), findsNothing);
      expect(changes, ['z2']);
    });

    testWidgets('search narrows the options and Enter picks the first match', (
      tester,
    ) async {
      _setSize(tester, const Size(1280, 800));
      final changes = await _pumpDropdown(tester, searchable: true);

      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '3');
      await tester.pumpAndSettle();
      expect(find.text('Zone 1'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(changes, ['z3']);
    });

    testWidgets('can clear the current selection', (tester) async {
      _setSize(tester, const Size(1280, 800));
      final changes = await _pumpDropdown(
        tester,
        value: 'z2',
        allowClear: true,
      );

      await tester.tap(find.text('Zone 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear selection'));
      await tester.pumpAndSettle();
      expect(changes, [null]);
    });
  });

  testWidgets('uses a bottom sheet on mobile', (tester) async {
    _setSize(tester, const Size(390, 844));
    final changes = await _pumpDropdown(tester);

    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tap(find.text('Zone 3'));
    await tester.pumpAndSettle();
    expect(changes, ['z3']);
  });
}
