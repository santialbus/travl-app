import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travl/features/trip/domain/entities/settlement_entity.dart';
import 'package:travl/features/trip/domain/services/expense_calculator.dart';
import 'package:travl/features/trip/presentation/providers/currency_provider.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../providers/users_provider.dart';
import '../../providers/settlement_provider.dart';
import 'expense_currency.dart';

class ExpenseSummarySection extends ConsumerStatefulWidget {
  final List<ExpenseEntity> expenses;
  final Map<String, Map<String, double>> balances;
  final List<String> usedCurrencies;
  final String tripId;

  const ExpenseSummarySection({
    required this.tripId,
    required this.expenses,
    required this.balances,
    required this.usedCurrencies,
  });

  @override
  ConsumerState<ExpenseSummarySection> createState() =>
      ExpenseSummarySectionState();
}

class ExpenseSummarySectionState extends ConsumerState<ExpenseSummarySection> {
  double _calculateTotal(Map<String, double> rates) {
    return ExpenseCalculator.calculateTotal(widget.expenses, rates);
  }

  Map<String, Map<String, double>> _calculateUserBreakdown(
    Map<String, double> rates,
  ) {
    return ExpenseCalculator.calculateUserBreakdown(widget.expenses, rates);
  }

  Map<String, double> _calculateConvertedBalances(
    Map<String, double> rates,
    List<SettlementEntity> settlements,
  ) {
    return ExpenseCalculator.calculateConvertedBalances(
      widget.expenses,
      rates,
      settlements,
    );
  }

  @override
  void initState() {
    super.initState();

    ref.listenManual(currentUserProvider, (previous, next) {
      final preferredCurrency = next.valueOrNull?.preferredCurrency;

      if (preferredCurrency != null &&
          widget.usedCurrencies.contains(preferredCurrency) &&
          ref.read(selectedCurrencyProvider) == null) {
        ref.read(selectedCurrencyProvider.notifier).state = preferredCurrency;
      }
    });
  }

  void _showCurrencySheet() {
    final selectedCurrency =
        ref.read(selectedCurrencyProvider) ?? widget.usedCurrencies.first;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textTertiary(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.tr('currency'),
                  style: AppTextStyles.h3,
                ),
                const SizedBox(height: 20),
                ...widget.usedCurrencies.map((currency) {
                  final isSelected = selectedCurrency == currency;

                  return InkWell(
                    onTap: () {
                      ref.read(selectedCurrencyProvider.notifier).state =
                          currency;
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$currency (${currencySymbol(currency)})',
                              style: AppTextStyles.bodyMedium,
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check,
                              color: AppColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Calcula quién debe a quién y cuánto
  Map<String, List<Map<String, dynamic>>> _calculateDebts(
    Map<String, double> rates,
    String selectedCurrency,
    List<SettlementEntity> settlements,
  ) {
    return ExpenseCalculator.calculateDebts(
      expenses: widget.expenses,
      rates: rates,
      selectedCurrency: selectedCurrency,
      settlements: settlements,
    );
  }

  void _showCalculationInfo({
    required Map<String, double> rates,
    required String selectedCurrency,
  }) {
    final total = _calculateTotal(rates);
    final breakdown = _calculateUserBreakdown(rates);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.4,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.textTertiary(context),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.error,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          context.tr('calculation_info'),
                          style: AppTextStyles.h3,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      context.tr('total_spent'),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textTertiary(context),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${currencySymbol(selectedCurrency)} ${total.toStringAsFixed(2)}',
                      style: AppTextStyles.h1.copyWith(
                        fontSize: 32,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      context.tr('expenses'),
                      style: AppTextStyles.h4,
                    ),
                    const SizedBox(height: 12),
                    ...widget.expenses
                        .where((expense) => !expense.isSettlement)
                        .map((expense) {
                      final rate = rates[expense.currency] ?? 1;
                      final converted = expense.amount * rate;
                      final originalSymbol = currencySymbol(expense.currency);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    expense.title,
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                  Text(
                                    '${originalSymbol} ${expense.amount.toStringAsFixed(2)} · ${expense.currency}',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.textTertiary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${currencySymbol(selectedCurrency)} ${converted.toStringAsFixed(2)}',
                              style: AppTextStyles.labelLarge,
                            ),
                          ],
                        ),
                      );
                    }),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(color: AppColors.divider),
                    ),
                    Text(
                      context.tr('balances'),
                      style: AppTextStyles.h4,
                    ),
                    const SizedBox(height: 12),
                    ...breakdown.entries.map((entry) {
                      final userId = entry.key;
                      final data = entry.value;

                      final userAsync = ref.watch(userNameProvider(userId));
                      final name = userAsync.maybeWhen(
                        data: (n) => n,
                        orElse: () => '...',
                      );

                      final paid = data['paid']!;
                      final share = data['share']!;
                      final balance = data['balance']!;
                      final positive = balance >= 0;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ),
                                Text(
                                  '${positive ? '+' : ''}${currencySymbol(selectedCurrency)} ${balance.toStringAsFixed(2)}',
                                  style: AppTextStyles.labelLarge.copyWith(
                                    color: positive
                                        ? AppColors.success
                                        : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${context.tr('paid')}: ${currencySymbol(selectedCurrency)} ${paid.toStringAsFixed(2)}',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textTertiary(context),
                              ),
                            ),
                            Text(
                              '${context.tr('share')}: ${currencySymbol(selectedCurrency)} ${share.toStringAsFixed(2)}',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textTertiary(context),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    Text(
                      context.tr('balance_explanation'),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textTertiary(context),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  SettlementEntity? _findSettlement(
    List<SettlementEntity> settlements,
    Map<String, dynamic> debt,
    String currency,
  ) {
    return ExpenseCalculator.findSettlement(settlements, debt, currency);
  }

  Future<void> _createSettlement({
    required Map<String, dynamic> debt,
    required String currency,
  }) async {
    await ref.read(settlementControllerProvider.notifier).createSettlement(
          tripId: widget.tripId,
          fromUserId: debt['from'] as String,
          toUserId: debt['to'] as String,
          amount: debt['amount'] as double,
          currency: currency,
        );
  }

  Future<void> _markSettlementAsPaid(String settlementId) async {
    await ref
        .read(settlementControllerProvider.notifier)
        .markAsPaid(settlementId);
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency =
        ref.watch(selectedCurrencyProvider) ?? widget.usedCurrencies.first;

    final settlementsAsync = ref.watch(tripSettlementsProvider(widget.tripId));

    final ratesAsync = ref.watch(
      currencyRatesProvider(
        CurrencyRatesParams(
          sourceCurrencies: widget.usedCurrencies,
          targetCurrency: selectedCurrency,
        ),
      ),
    );

    final convertedBalances = <String, double>{};
    final debts = <String, List<Map<String, dynamic>>>{};

    if (ratesAsync.hasValue && settlementsAsync.hasValue) {
      final rates = ratesAsync.value!;
      final settlements = settlementsAsync.value!;

      convertedBalances.addAll(
        _calculateConvertedBalances(
          rates,
          settlements,
        ),
      );

      debts.addAll(
        _calculateDebts(
          rates,
          selectedCurrency,
          settlements,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('total_spent'),
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textTertiary(context),
                  letterSpacing: 1.2,
                ),
              ),
              InkWell(
                onTap: _showCurrencySheet,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        selectedCurrency,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          ratesAsync.when(
            loading: () => const SizedBox(
              height: 43,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stackTrace) => Text(
              'Error loading currency rates',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textTertiary(context),
              ),
            ),
            data: (rates) {
              final total = _calculateTotal(rates);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '${currencySymbol(selectedCurrency)} ${total.toStringAsFixed(2)}',
                    style: AppTextStyles.h1.copyWith(
                      fontSize: 36,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _showCalculationInfo(
                      rates: rates,
                      selectedCurrency: selectedCurrency,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.info_outline,
                        size: 20,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          // Balances por persona
          if (convertedBalances.isNotEmpty) ...[
            Text(
              context.tr('balances').toUpperCase(),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textTertiary(context),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            ...convertedBalances.entries.map((entry) {
              final userId = entry.key;
              final balance = entry.value;
              final userAsync = ref.watch(userNameProvider(userId));
              final name = userAsync.maybeWhen(
                data: (n) => n,
                orElse: () => '...',
              );
              final positive = balance >= 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.card(context),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: AppTextStyles.bodyMedium),
                          Text(
                            positive
                                ? context.tr('gets_back')
                                : context.tr('owes'),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textTertiary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${positive ? '+' : ''}${currencySymbol(selectedCurrency)} ${balance.toStringAsFixed(2)}',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: positive ? AppColors.success : AppColors.error,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          // Divider
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: AppColors.divider),
          ),

          // Quién debe a quién
          if (debts.isNotEmpty) ...[
            Text(
              context.tr('settlements').toUpperCase(),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textTertiary(context),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            settlementsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Text(
                error.toString(),
                style: AppTextStyles.bodySmall,
              ),
              data: (settlements) {
                return Column(
                  children: [
                    ...debts.entries.expand((currencyEntry) {
                      final currency = currencyEntry.key;

                      return currencyEntry.value.map((debt) {
                        final fromAsync =
                            ref.watch(userNameProvider(debt['from']));
                        final toAsync = ref.watch(userNameProvider(debt['to']));

                        final fromName = fromAsync.maybeWhen(
                          data: (n) => n,
                          orElse: () => '...',
                        );
                        final toName = toAsync.maybeWhen(
                          data: (n) => n,
                          orElse: () => '...',
                        );

                        final amount = debt['amount'] as double;

                        final settlement = _findSettlement(
                          settlements,
                          debt,
                          currency,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.error.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    fromName.isNotEmpty
                                        ? fromName[0].toUpperCase()
                                        : '?',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: AppColors.error,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: AppColors.textTertiary(context),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.success.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    toName.isNotEmpty
                                        ? toName[0].toUpperCase()
                                        : '?',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: AppColors.success,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: AppTextStyles.bodySmall,
                                    children: [
                                      TextSpan(
                                        text: fromName,
                                        style: TextStyle(
                                          color: AppColors.textPrimary(context),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' ${context.tr('owes')} ',
                                        style: TextStyle(
                                          color:
                                              AppColors.textTertiary(context),
                                        ),
                                      ),
                                      TextSpan(
                                        text: toName,
                                        style: TextStyle(
                                          color: AppColors.textPrimary(context),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${currencySymbol(currency)} ${amount.toStringAsFixed(2)}',
                                    style: AppTextStyles.labelLarge.copyWith(
                                      color: settlement?.isPaid == true
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (settlement == null)
                                    GestureDetector(
                                      onTap: () async {
                                        await _createSettlement(
                                          debt: debt,
                                          currency: currency,
                                        );
                                      },
                                      child: Text(
                                        context.tr('create_settlement'),
                                        style:
                                            AppTextStyles.labelSmall.copyWith(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    )
                                  else if (settlement.isPaid)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          size: 14,
                                          color: AppColors.success,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          context.tr('paid'),
                                          style:
                                              AppTextStyles.labelSmall.copyWith(
                                            color: AppColors.success,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    GestureDetector(
                                      onTap: () async {
                                        await _markSettlementAsPaid(
                                            settlement.id);
                                      },
                                      child: Text(
                                        context.tr('mark_as_paid'),
                                        style:
                                            AppTextStyles.labelSmall.copyWith(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      });
                    }),
                  ],
                );
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: AppColors.divider),
            ),
          ],

          // Si todo está saldado
          if (debts.isEmpty && widget.balances.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('all_settled'),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
