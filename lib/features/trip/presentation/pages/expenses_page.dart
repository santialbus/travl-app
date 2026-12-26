import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:travl/features/trip/presentation/providers/permissions_provider.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/services/expense_calculator.dart';
import '../providers/expenses_provider.dart';
import '../widgets/expenses/add_expense_bottom_sheet.dart';
import '../widgets/expenses/empty_expenses.dart';
import '../widgets/expenses/expense_date_group.dart';
import '../widgets/expenses/expense_summary_section.dart';
import '../providers/trip_provider.dart';

class ExpensesPage extends ConsumerWidget {
  final String tripId;
  final bool isReadOnly;

  const ExpensesPage(
      {super.key, required this.tripId, this.isReadOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(tripExpensesProvider(tripId));

    return expensesAsync.when(
      data: (expenses) => _ExpensesContent(
        tripId: tripId,
        expenses: expenses,
        isReadOnly: isReadOnly,
      ),
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(
            child: Text(
          context.tr('generic_error', params: {'error': e.toString()}),
        )),
      ),
    );
  }
}

class _ExpensesContent extends ConsumerWidget {
  final String tripId;
  final List<ExpenseEntity> expenses;
  final bool isReadOnly;

  const _ExpensesContent({
    required this.tripId,
    required this.expenses,
    this.isReadOnly = false,
  });

  Map<String, Map<String, double>> _calculateBalances() {
    return ExpenseCalculator.calculateBalances(expenses);
  }

  Map<String, List<ExpenseEntity>> _groupByDate() {
    final grouped = <String, List<ExpenseEntity>>{};

    for (final expense in expenses) {
      final dateKey = DateFormat('MMM dd', Intl.getCurrentLocale())
          .format(expense.createdAt)
          .toUpperCase();

      grouped.putIfAbsent(dateKey, () => []).add(expense);
    }

    return grouped;
  }

  void _showAddExpenseSheet(BuildContext context, WidgetRef ref) async {
    final user = await ref.read(currentUserProvider.future);
    final trip = await ref.read(tripRepositoryProvider).getTrip(tripId);

    if (user == null) return;
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      //backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AddExpenseBottomSheet(
        tripId: tripId,
        userId: user.id,
        members: trip.members.map((m) => m.userId).toList(),
      ),
    );
  }

  void _showEditExpenseSheet(
    BuildContext context,
    WidgetRef ref,
    ExpenseEntity expense,
  ) async {
    final user = await ref.read(currentUserProvider.future);
    final trip = await ref.read(tripRepositoryProvider).getTrip(tripId);

    if (user == null) return;
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AddExpenseBottomSheet(
        tripId: tripId,
        userId: user.id,
        members: trip.members.map((m) => m.userId).toList(),
        expenseToEdit: expense,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(currentMemberProvider(tripId));
    final canManageAll =
        !isReadOnly && (member?.isHost == true || member?.isCoHost == true);
    final balances = _calculateBalances();
    final grouped = _groupByDate();
    final usedCurrencies = expenses.map((e) => e.currency).toSet().toList();

    return Scaffold(
      body: ResponsiveBody(
        child: expenses.isEmpty
            ? EmptyExpenses(
                onAdd: isReadOnly
                    ? null
                    : () => _showAddExpenseSheet(context, ref),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExpenseSummarySection(
                      tripId: tripId,
                      expenses: expenses,
                      balances: balances,
                      usedCurrencies: usedCurrencies,
                    ),
                    const SizedBox(height: 8),
                    ...grouped.entries.map((entry) {
                      return ExpenseDateGroup(
                        date: entry.key,
                        expenses: entry.value,
                        canManageAll: canManageAll,
                        userId: ref.watch(currentUserProvider).value?.id,
                        isReadOnly: isReadOnly,
                        onDelete: (id) => ref
                            .read(expenseControllerProvider.notifier)
                            .deleteExpense(id),
                        onEdit: (expense) =>
                            _showEditExpenseSheet(context, ref, expense),
                      );
                    }),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
      ),
      floatingActionButton: isReadOnly
          ? null
          : FloatingActionButton(
              onPressed: () => _showAddExpenseSheet(context, ref),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: Colors.white),
            ),
    );
  }
}
