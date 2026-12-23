import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

class AppTableColumn {
  const AppTableColumn(this.label, {this.numeric = false});

  final String label;
  final bool numeric;
}

class AppDataTable extends StatelessWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.rowHeight = 68,
  });

  final List<AppTableColumn> columns;
  final List<DataRow> rows;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: WidgetStateProperty.all(AppColors.surface),
              dataRowColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.hovered)
                    ? AppColors.hover
                    : AppColors.surface,
              ),
              headingRowHeight: 48,
              horizontalMargin: AppSpacing.lg - AppSpacing.xxs,
              columnSpacing: AppSpacing.md,
              dataRowMinHeight: rowHeight,
              dataRowMaxHeight: rowHeight + 8,
              dividerThickness: 1,
              columns: [
                for (final column in columns)
                  DataColumn(
                    numeric: column.numeric,
                    label: Text(
                      column.label.toUpperCase(),
                      style: AppFonts.style(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
              ],
              rows: rows,
            ),
          ),
        ),
      ),
    );
  }
}
