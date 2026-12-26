import 'package:flutter_test/flutter_test.dart';
import 'package:travl/features/trip/domain/services/expense_calculator.dart';

import '../helpers/fixtures.dart';

void main() {
  const ratesEur = {'EUR': 1.0, 'USD': 0.9, 'GBP': 1.2};

  group('splitAmount', () {
    test('splits equally across participants', () {
      final item = expense(amount: 90, participants: ['a', 'b', 'c']);
      expect(item.splitAmount, 30);
    });

    test('returns the full amount when there are no participants', () {
      final item = expense(amount: 40, participants: []);
      expect(item.splitAmount, 40);
    });

    test('keeps repeating decimals without rounding the split itself', () {
      final item = expense(amount: 10, participants: ['a', 'b', 'c']);
      expect(item.splitAmount, closeTo(3.333333, 0.000001));
    });
  });

  group('calculateBalances', () {
    test('equal split leaves payer positive and others negative', () {
      final balances = ExpenseCalculator.calculateBalances([
        expense(
          amount: 90,
          paidBy: 'a',
          participants: ['a', 'b', 'c'],
        ),
      ]);

      expect(balances['EUR']!['a'], closeTo(60, 0.0001));
      expect(balances['EUR']!['b'], closeTo(-30, 0.0001));
      expect(balances['EUR']!['c'], closeTo(-30, 0.0001));
    });

    test('ignores settlements and expenses without participants', () {
      final balances = ExpenseCalculator.calculateBalances([
        expense(isSettlement: true, amount: 50),
        expense(id: 'empty', participants: [], amount: 20),
      ]);

      expect(balances, isEmpty);
    });

    test('tracks each currency separately', () {
      final balances = ExpenseCalculator.calculateBalances([
        expense(
          amount: 100,
          currency: 'EUR',
          paidBy: 'a',
          participants: ['a', 'b'],
        ),
        expense(
          id: 'usd',
          amount: 40,
          currency: 'USD',
          paidBy: 'b',
          participants: ['a', 'b'],
        ),
      ]);

      expect(balances['EUR']!['a'], closeTo(50, 0.0001));
      expect(balances['USD']!['b'], closeTo(20, 0.0001));
      expect(balances['USD']!['a'], closeTo(-20, 0.0001));
    });

    test('accumulates expenses paid by different members', () {
      final balances = ExpenseCalculator.calculateBalances([
        expense(
          amount: 60,
          paidBy: 'a',
          participants: ['a', 'b'],
        ),
        expense(
          id: 'exp-2',
          amount: 20,
          paidBy: 'b',
          participants: ['a', 'b'],
        ),
      ]);

      expect(balances['EUR']!['a'], closeTo(20, 0.0001));
      expect(balances['EUR']!['b'], closeTo(-20, 0.0001));
    });

    test('handles a single participant who paid their own expense', () {
      final balances = ExpenseCalculator.calculateBalances([
        expense(amount: 15, paidBy: 'a', participants: ['a']),
      ]);

      expect(balances['EUR']!['a'], closeTo(0, 0.0001));
    });
  });

  group('calculateTotal', () {
    test('converts every expense and skips settlements', () {
      final total = ExpenseCalculator.calculateTotal(
        [
          expense(amount: 100, currency: 'EUR'),
          expense(id: 'usd', amount: 10, currency: 'USD'),
          expense(id: 'set', amount: 50, isSettlement: true),
        ],
        ratesEur,
      );

      expect(total, closeTo(109, 0.0001));
    });

    test('falls back to rate 1 when a currency is missing', () {
      final total = ExpenseCalculator.calculateTotal(
        [expense(amount: 25, currency: 'JPY')],
        ratesEur,
      );

      expect(total, 25);
    });
  });

  group('calculateUserBreakdown', () {
    test('computes paid, share and balance after conversion', () {
      final breakdown = ExpenseCalculator.calculateUserBreakdown(
        [
          expense(
            amount: 10,
            currency: 'USD',
            paidBy: 'a',
            participants: ['a', 'b'],
          ),
        ],
        ratesEur,
      );

      expect(breakdown['a']!['paid'], closeTo(9, 0.0001));
      expect(breakdown['a']!['share'], closeTo(4.5, 0.0001));
      expect(breakdown['a']!['balance'], closeTo(4.5, 0.0001));
      expect(breakdown['b']!['paid'], 0);
      expect(breakdown['b']!['share'], closeTo(4.5, 0.0001));
      expect(breakdown['b']!['balance'], closeTo(-4.5, 0.0001));
    });
  });

  group('settlements and converted balances', () {
    test('paid settlement moves balance toward zero', () {
      final balances = ExpenseCalculator.calculateConvertedBalances(
        [
          expense(
            amount: 90,
            paidBy: 'a',
            participants: ['a', 'b', 'c'],
          ),
        ],
        ratesEur,
        [
          settlement(
            fromUserId: 'b',
            toUserId: 'a',
            amount: 30,
            isPaid: true,
          ),
        ],
      );

      expect(balances['a'], closeTo(30, 0.0001));
      expect(balances['b'], closeTo(0, 0.0001));
      expect(balances['c'], closeTo(-30, 0.0001));
    });

    test('unpaid settlements do not change balances', () {
      final balances = ExpenseCalculator.calculateConvertedBalances(
        [
          expense(
            amount: 90,
            paidBy: 'a',
            participants: ['a', 'b', 'c'],
          ),
        ],
        ratesEur,
        [settlement(fromUserId: 'b', toUserId: 'a', amount: 30)],
      );

      expect(balances['b'], closeTo(-30, 0.0001));
    });

    test('fully paid settlements bring every balance to zero', () {
      final balances = ExpenseCalculator.calculateConvertedBalances(
        [
          expense(
            amount: 90,
            paidBy: 'a',
            participants: ['a', 'b', 'c'],
          ),
        ],
        ratesEur,
        [
          settlement(
            id: 's1',
            fromUserId: 'b',
            toUserId: 'a',
            amount: 30,
            isPaid: true,
          ),
          settlement(
            id: 's2',
            fromUserId: 'c',
            toUserId: 'a',
            amount: 30,
            isPaid: true,
          ),
        ],
      );

      expect(balances['a'], closeTo(0, 0.0001));
      expect(balances['b'], closeTo(0, 0.0001));
      expect(balances['c'], closeTo(0, 0.0001));
    });
  });

  group('calculateDebts', () {
    test('creates one transfer per debtor for a three-person split', () {
      final debts = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(
            amount: 90,
            paidBy: 'a',
            participants: ['a', 'b', 'c'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      final transfers = debts['EUR']!;
      expect(transfers, hasLength(2));
      expect(transfers.every((d) => d['to'] == 'a'), isTrue);
      expect(
        transfers.map((d) => d['amount'] as double).fold(0.0, (a, b) => a + b),
        closeTo(60, 0.0001),
      );
    });

    test('treats balances within 0.01 as settled', () {
      final debts = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(
            amount: 10.01,
            paidBy: 'a',
            participants: ['a', 'b'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      // share is 5.005, so b owes 5.005 which is above the threshold
      expect(debts['EUR'], isNotEmpty);

      final tiny = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(
            amount: 0.02,
            paidBy: 'a',
            participants: ['a', 'b'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      // each share is 0.01, balance magnitude is 0.01 which is NOT > 0.01
      expect(tiny['EUR'], isEmpty);
    });

    test('returns no debts when everyone is even', () {
      final debts = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(amount: 40, paidBy: 'a', participants: ['a', 'b']),
          expense(
            id: 'exp-2',
            amount: 40,
            paidBy: 'b',
            participants: ['a', 'b'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      expect(debts['EUR'], isEmpty);
    });

    test('matches the largest debtor with the largest creditor first', () {
      final debts = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(
            amount: 90,
            paidBy: 'rich',
            participants: ['rich', 'mid', 'poor'],
          ),
          expense(
            id: 'exp-2',
            amount: 30,
            paidBy: 'mid',
            participants: ['rich', 'mid', 'poor'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      expect(debts['EUR'], isNotEmpty);
      expect(debts['EUR']!.first['from'], 'poor');
    });

    test('converts multi-currency debts into the selected currency', () {
      final debts = ExpenseCalculator.calculateDebts(
        expenses: [
          expense(
            amount: 10,
            currency: 'USD',
            paidBy: 'a',
            participants: ['a', 'b'],
          ),
        ],
        rates: ratesEur,
        selectedCurrency: 'EUR',
        settlements: const [],
      );

      expect(debts['EUR']!.single['amount'], closeTo(4.5, 0.0001));
    });
  });

  group('findSettlement', () {
    test('matches from, to, currency and amount within 0.01', () {
      final found = ExpenseCalculator.findSettlement(
        [
          settlement(amount: 30.004, currency: 'EUR'),
        ],
        {'from': 'user-2', 'to': 'user-1', 'amount': 30.0},
        'EUR',
      );

      expect(found, isNotNull);
    });

    test('returns null when the amount differs by 0.01 or more', () {
      final found = ExpenseCalculator.findSettlement(
        [settlement(amount: 30.02)],
        {'from': 'user-2', 'to': 'user-1', 'amount': 30.0},
        'EUR',
      );

      expect(found, isNull);
    });
  });

  group('currencySymbol', () {
    test('maps known currencies and falls back to the code', () {
      expect(ExpenseCalculator.currencySymbol('EUR'), '€');
      expect(ExpenseCalculator.currencySymbol('USD'), '\$');
      expect(ExpenseCalculator.currencySymbol('GBP'), '£');
      expect(ExpenseCalculator.currencySymbol('CNY'), '¥');
      expect(ExpenseCalculator.currencySymbol('JPY'), 'JPY');
    });
  });
}
