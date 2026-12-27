import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/expense_entity.dart';
import 'expense_row.dart';

class ExpenseDateGroup extends StatelessWidget {
  final String date;
  final List<ExpenseEntity> expenses;
  final Function(String) onDelete;
  final bool canManageAll;
  final String? userId;
  final bool isReadOnly;
  final Function(ExpenseEntity) onEdit;

  const ExpenseDateGroup({
    required this.date,
    required this.expenses,
    required this.canManageAll,
    required this.userId,
    required this.isReadOnly,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            date,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textTertiary(context),
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
        ),
        ...expenses.map((e) => ExpenseRow(
              expense: e,
              canManage: !isReadOnly &&
                  !e.isSettlement &&
                  (canManageAll || e.paidBy == userId),
              onEdit: () => onEdit(e),
              onDelete: () => onDelete(e.id),
            )),
      ],
    );
  }
}
