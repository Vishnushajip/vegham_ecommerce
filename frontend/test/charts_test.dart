import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/core/theme/app_colors.dart';
import 'package:vegham_ecommerce/core/widgets/charts/app_charts.dart';
import 'package:vegham_ecommerce/features/admin/dashboard/admin_dashboard_view.dart';
import 'package:vegham_ecommerce/features/shared/models/domain_models.dart';

void main() {
  const data = [
    ChartDatum(label: 'Total', value: 12, color: AppColors.primary),
    ChartDatum(label: 'Pending', value: 0, color: AppColors.accent),
  ];

  for (final width in [320.0, 800.0, 1920.0]) {
    testWidgets('charts render without overflow at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  AppBarChart(data: data),
                  AppDonutChart(
                    data: data,
                    centerValue: '12',
                    centerLabel: 'shops',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text('12'), findsWidgets);
    });
  }

  for (final width in [360.0, 900.0, 1440.0]) {
    testWidgets(
      'dashboard charts lay out inside a scroll view at ${width.toInt()}px',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DashboardCharts(
                  stats: DashboardStatsModel(
                    totalShops: 5,
                    activeShops: 3,
                    pendingShops: 1,
                    rejectedShops: 1,
                    totalProducts: 24,
                    updatedAt: '',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.text('Shops by status'), findsOneWidget);
        expect(find.text('Approval breakdown'), findsOneWidget);
      },
    );
  }
}
