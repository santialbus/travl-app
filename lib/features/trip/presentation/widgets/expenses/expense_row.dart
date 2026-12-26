import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/trip/presentation/providers/currency_provider.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../providers/users_provider.dart';
import 'expense_currency.dart';

class ExpenseRow extends ConsumerWidget {
  final ExpenseEntity expense;
  final VoidCallback onDelete;
  final bool canManage;
  final VoidCallback onEdit;

  const ExpenseRow({
    required this.expense,
    required this.canManage,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameAsync = ref.watch(userNameProvider(expense.paidBy));
    final paidByName = nameAsync.maybeWhen(
      data: (n) => n,
      orElse: () => '...',
    );

    final symbol = currencySymbol(expense.currency);
    final selectedCurrency = ref.watch(selectedCurrencyProvider);
    final targetCurrency = selectedCurrency ?? expense.currency;
    final isSettlement = expense.isSettlement;

    final ratesAsync = ref.watch(
      currencyRatesProvider(
        CurrencyRatesParams(
          sourceCurrencies: [expense.currency],
          targetCurrency: targetCurrency,
        ),
      ),
    );

    return Dismissible(
      key: Key(expense.id),
      direction:
          canManage ? DismissDirection.horizontal : DismissDirection.none,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit();
          return false;
        }

        if (direction == DismissDirection.endToStart) {
          onDelete();
          return true;
        }

        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: AppColors.primary,
        child: const Icon(
          Icons.edit_outlined,
          color: Colors.white,
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: AppColors.error,
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                expense.category.emoji,
                style: const TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isSettlement
                          ? AppColors.success
                          : AppColors.textPrimary(context),
                      fontWeight: isSettlement ? FontWeight.w600 : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    expense.participants.length == 1
                        ? ref.tr(
                            'paid_by_one_person',
                            params: {'name': paidByName},
                          )
                        : ref.tr(
                            'paid_by_with_count',
                            params: {
                              'name': paidByName,
                              'count': expense.participants.length.toString(),
                            },
                          ),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ),
            ),
            if (canManage)
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                color: AppColors.textSecondary(context),
                tooltip: ref.tr('edit'),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$symbol ${expense.amount.toStringAsFixed(2)}',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: isSettlement
                        ? AppColors.success
                        : AppColors.textPrimary(context),
                  ),
                ),
                if (expense.currency != targetCurrency)
                  ratesAsync.when(
                    data: (rates) {
                      final rate = rates[expense.currency] ?? 1;
                      final convertedAmount = expense.amount * rate;

                      return Text(
                        '${currencySymbol(targetCurrency)} ${convertedAmount.toStringAsFixed(2)}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textTertiary(context),
                        ),
                      );
                    },
                    loading: () => Text(
                      '...',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textTertiary(context),
                      ),
                    ),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                if (!isSettlement) ...[
                  const SizedBox(height: 3),
                  Text(
                    '$symbol ${expense.splitAmount.toStringAsFixed(2)}/p',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
