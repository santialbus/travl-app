import '../entities/expense_entity.dart';
import '../entities/settlement_entity.dart';

/// Pure expense, balance, conversion and settlement calculations.
///
/// Extracted from the expenses UI so the same rules can be unit-tested
/// without Flutter, Firebase or currency network calls.
class ExpenseCalculator {
  ExpenseCalculator._();

  /// Balances whose absolute value is at or below this threshold are treated
  /// as settled.
  static const double settlementThreshold = 0.01;

  /// Per-currency balances: positive means the member is owed money.
  static Map<String, Map<String, double>> calculateBalances(
    List<ExpenseEntity> expenses,
  ) {
    final balances = <String, Map<String, double>>{};

    for (final expense in expenses) {
      if (expense.isSettlement || expense.participants.isEmpty) continue;

      final currencyBalances = balances.putIfAbsent(expense.currency, () => {});
      final splitAmount = expense.amount / expense.participants.length;

      currencyBalances[expense.paidBy] =
          (currencyBalances[expense.paidBy] ?? 0) + expense.amount;

      for (final participant in expense.participants) {
        currencyBalances[participant] =
            (currencyBalances[participant] ?? 0) - splitAmount;
      }
    }

    return balances;
  }

  /// Total spent converted into the target currency. Settlements are ignored.
  static double calculateTotal(
    List<ExpenseEntity> expenses,
    Map<String, double> rates,
  ) {
    return expenses.fold(0, (total, expense) {
      if (expense.isSettlement) return total;

      final rate = rates[expense.currency] ?? 1;
      return total + (expense.amount * rate);
    });
  }

  /// Paid / share / balance per member, converted with [rates].
  static Map<String, Map<String, double>> calculateUserBreakdown(
    List<ExpenseEntity> expenses,
    Map<String, double> rates,
  ) {
    final breakdown = <String, Map<String, double>>{};

    for (final expense in expenses) {
      if (expense.isSettlement || expense.participants.isEmpty) continue;

      final rate = rates[expense.currency] ?? 1;
      final convertedAmount = expense.amount * rate;
      final convertedShare =
          (expense.amount / expense.participants.length) * rate;

      final payer = breakdown.putIfAbsent(
        expense.paidBy,
        () => {'paid': 0, 'share': 0},
      );

      payer['paid'] = payer['paid']! + convertedAmount;

      for (final participant in expense.participants) {
        final user = breakdown.putIfAbsent(
          participant,
          () => {'paid': 0, 'share': 0},
        );

        user['share'] = user['share']! + convertedShare;
      }
    }

    for (final user in breakdown.entries) {
      user.value['balance'] = user.value['paid']! - user.value['share']!;
    }

    return breakdown;
  }

  /// Converted balances after applying paid settlements.
  static Map<String, double> calculateConvertedBalances(
    List<ExpenseEntity> expenses,
    Map<String, double> rates,
    List<SettlementEntity> settlements,
  ) {
    final breakdown = calculateUserBreakdown(expenses, rates);

    for (final settlement in settlements) {
      if (!settlement.isPaid) continue;

      final rate = rates[settlement.currency] ?? 1;
      final convertedAmount = settlement.amount * rate;

      final from = breakdown.putIfAbsent(
        settlement.fromUserId,
        () => {'paid': 0, 'share': 0, 'balance': 0},
      );

      final to = breakdown.putIfAbsent(
        settlement.toUserId,
        () => {'paid': 0, 'share': 0, 'balance': 0},
      );

      from['balance'] = (from['balance'] ?? 0) + convertedAmount;
      to['balance'] = (to['balance'] ?? 0) - convertedAmount;
    }

    return {
      for (final entry in breakdown.entries) entry.key: entry.value['balance']!,
    };
  }

  /// Who owes whom, keyed by [selectedCurrency]. Uses the 0.01 threshold.
  static Map<String, List<Map<String, dynamic>>> calculateDebts({
    required List<ExpenseEntity> expenses,
    required Map<String, double> rates,
    required String selectedCurrency,
    required List<SettlementEntity> settlements,
  }) {
    final balances = calculateConvertedBalances(
      expenses,
      rates,
      settlements,
    );

    final debtors = <String, double>{};
    final creditors = <String, double>{};

    balances.forEach((userId, balance) {
      if (balance < -settlementThreshold) {
        debtors[userId] = balance.abs();
      } else if (balance > settlementThreshold) {
        creditors[userId] = balance;
      }
    });

    final debts = <Map<String, dynamic>>[];

    final debtorList = debtors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final creditorList = creditors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    int i = 0;
    int j = 0;

    while (i < debtorList.length && j < creditorList.length) {
      final debtor = debtorList[i];
      final creditor = creditorList[j];

      final amount =
          debtor.value < creditor.value ? debtor.value : creditor.value;

      if (amount > settlementThreshold) {
        debts.add({
          'from': debtor.key,
          'to': creditor.key,
          'amount': amount,
        });
      }

      debtorList[i] = MapEntry(debtor.key, debtor.value - amount);
      creditorList[j] = MapEntry(creditor.key, creditor.value - amount);

      if (debtorList[i].value < settlementThreshold) i++;
      if (creditorList[j].value < settlementThreshold) j++;
    }

    return {
      selectedCurrency: debts,
    };
  }

  /// Finds a settlement matching a calculated debt within the 0.01 threshold.
  static SettlementEntity? findSettlement(
    List<SettlementEntity> settlements,
    Map<String, dynamic> debt,
    String currency,
  ) {
    return settlements.cast<SettlementEntity?>().firstWhere(
          (settlement) =>
              settlement!.fromUserId == debt['from'] &&
              settlement.toUserId == debt['to'] &&
              settlement.currency == currency &&
              (settlement.amount - (debt['amount'] as double)).abs() <
                  settlementThreshold,
          orElse: () => null,
        );
  }

  static String currencySymbol(String currency) {
    switch (currency) {
      case 'EUR':
        return '€';
      case 'USD':
        return '\$';
      case 'GBP':
        return '£';
      case 'CNY':
        return '¥';
      default:
        return currency;
    }
  }
}
