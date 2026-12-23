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
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: WidgetStateProperty.all(AppColors.surfaceMuted),
              headingRowHeight: 44,
              horizontalMargin: AppSpacing.md,
              columnSpacing: AppSpacing.md,
              dataRowMinHeight: rowHeight,
              dataRowMaxHeight: rowHeight + 8,
              dividerThickness: 1,
              columns: [
                for (final column in columns)
                  DataColumn(
                    numeric: column.numeric,
                    label: Text(
                      column.label,
                      style: AppFonts.hint.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.2,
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
