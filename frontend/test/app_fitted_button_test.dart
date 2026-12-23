import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_fonts.dart';
import 'package:vegham_ecommerce/core/theme/app_theme.dart';
import 'package:vegham_ecommerce/core/widgets/buttons/app_button.dart';
import 'package:vegham_ecommerce/core/widgets/icons/app_icon.dart';

const _label = 'Edit permissions';
const _shortLabel = 'Edit';
const _chrome = AppButton.contentInset * 2 + 4;
const _iconSpace = AppButton.iconSize + AppButton.iconGap;

double _textWidth(String text) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: AppFonts.button),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

Future<void> _pumpAt(WidgetTester tester, double width) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: AppFittedButton(
              label: _label,
              shortLabel: _shortLabel,
              icon: AppIcons.edit,
              variant: AppButtonVariant.outlined,
              onPressed: () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the full label and the icon when both fit', (
    tester,
  ) async {
    await _pumpAt(tester, _textWidth(_label) + _iconSpace + _chrome + 8);

    expect(find.text(_label), findsOneWidget);
    expect(find.byType(AppIcon), findsOneWidget);
  });

  testWidgets('drops the icon before shortening the label', (tester) async {
    await _pumpAt(tester, _textWidth(_label) + _chrome + 8);

    expect(find.text(_label), findsOneWidget);
    expect(find.byType(AppIcon), findsNothing);
  });

  testWidgets('falls back to the short label when the full one cannot fit', (
    tester,
  ) async {
    final width = _textWidth(_label) + _chrome - 8;
    expect(_textWidth(_shortLabel) + _iconSpace + _chrome, lessThan(width));

    await _pumpAt(tester, width);

    expect(find.text(_shortLabel), findsOneWidget);
    expect(find.text(_label), findsNothing);
    expect(find.byType(AppIcon), findsOneWidget);
  });

  testWidgets('fills the width it is given', (tester) async {
    const width = 320.0;
    await _pumpAt(tester, width);

    expect(tester.getSize(find.byType(AppButton)).width, width);
  });
}
