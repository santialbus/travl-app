import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/localization/app_strings.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../providers/expenses_provider.dart';
import '../../providers/users_provider.dart';

class AddExpenseBottomSheet extends ConsumerStatefulWidget {
  final String tripId;
  final String userId;
  final List<String> members;
  final ExpenseEntity? expenseToEdit;

  const AddExpenseBottomSheet({
    super.key,
    required this.tripId,
    required this.userId,
    required this.members,
    this.expenseToEdit,
  });

  @override
  ConsumerState<AddExpenseBottomSheet> createState() =>
      _AddExpenseBottomSheetState();
}

class _AddExpenseBottomSheetState extends ConsumerState<AddExpenseBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  ExpenseCategory _category = ExpenseCategory.food;
  String _currency = 'EUR';
  late List<String> _selectedParticipants;

  // Currencies con símbolo
  final _currencies = {
    'EUR': '€',
    'USD': '\$',
    'GBP': '£',
    'CNY': '¥',
  };

  @override
  void initState() {
    super.initState();

    final expense = widget.expenseToEdit;

    if (expense != null) {
      _titleController.text = expense.title;
      _amountController.text = expense.amount.toStringAsFixed(2);
      _category = expense.category;
      _currency = expense.currency;
      _selectedParticipants = List.from(expense.participants);
    } else {
      _selectedParticipants = List.from(widget.members);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _toggleParticipant(String userId) {
    setState(() {
      if (_selectedParticipants.contains(userId)) {
        // No permitir deseleccionar si solo queda uno
        if (_selectedParticipants.length > 1) {
          _selectedParticipants.remove(userId);
        }
      } else {
        _selectedParticipants.add(userId);
      }
    });
  }

  double get _splitAmount {
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (_selectedParticipants.isEmpty) return 0;
    return amount / _selectedParticipants.length;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final expense = widget.expenseToEdit;
    final controller = ref.read(expenseControllerProvider.notifier);
    final success = expense == null
        ? await controller.createExpense(
            tripId: widget.tripId,
            title: _titleController.text.trim(),
            amount: double.parse(_amountController.text),
            currency: _currency,
            paidBy: widget.userId,
            createdBy: widget.userId, // NUEVO
            participants: _selectedParticipants,
            category: _category,
          )
        : await controller.updateExpense(
            expenseId: expense.id,
            title: _titleController.text.trim(),
            amount: double.parse(_amountController.text),
            currency: _currency,
            participants: _selectedParticipants,
            category: _category,
          );

    if (!mounted) return;
    if (success) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expenseControllerProvider);
    final symbol = _currencies[_currency] ?? _currency;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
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

              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        widget.expenseToEdit == null
                            ? 'add_expense'
                            : 'edit_expense',
                      ),
                      style: AppTextStyles.h3,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Category
              Text(
                context.tr('category').toUpperCase(),
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textTertiary(context),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ExpenseCategory.values.map((cat) {
                  final isSelected = _category == cat;
                  return InkWell(
                    onTap: () => setState(() => _category = cat),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : AppColors.card(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(cat.emoji),
                          const SizedBox(width: 6),
                          Text(
                            cat.value,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // Title
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: context.tr('title'),
                  hintText: context.tr('title_required'),
                ),
                validator: (v) => v == null || v.isEmpty
                    ? context.tr('title_required')
                    : null,
                textCapitalization: TextCapitalization.sentences,
              ),

              const SizedBox(height: 16),

              // Currency selector
              Text(
                context.tr('currency').toUpperCase(),
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textTertiary(context),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: _currencies.entries.map((entry) {
                  final isSelected = _currency == entry.key;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => setState(() => _currency = entry.key),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : AppColors.card(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                entry.value,
                                style: AppTextStyles.h4.copyWith(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textSecondary(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                entry.key,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textTertiary(context),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              // Amount
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: context.tr('amount'),
                  hintText: context.tr('amount_hint'),
                  prefixText: '$symbol  ',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}), // Actualizar split preview
                validator: (v) {
                  if (v == null || v.isEmpty) return context.tr('required');
                  if (double.tryParse(v) == null)
                    return context.tr('invalid_amount');
                  if (double.parse(v) <= 0)
                    return context.tr('amount_greater_than_zero');
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Participants
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('split_with').toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textTertiary(context),
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  Text(
                    '${_selectedParticipants.length} of ${widget.members.length}',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textTertiary(context),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Members list
              ...widget.members.map((memberId) {
                final nameAsync = ref.watch(userNameProvider(memberId));
                final name = nameAsync.maybeWhen(
                  data: (n) => n,
                  orElse: () => '...',
                );
                final isSelected = _selectedParticipants.contains(memberId);
                final isCurrentUser = memberId == widget.userId;

                return InkWell(
                  onTap: () => _toggleParticipant(memberId),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : AppColors.card(context),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Name
                        Expanded(
                          child: Text(
                            isCurrentUser
                                ? context.tr(
                                    'you_label',
                                    params: {'name': name},
                                  )
                                : name,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),

                        // Split amount preview
                        if (isSelected && _splitAmount > 0)
                          Text(
                            '$symbol ${_splitAmount.toStringAsFixed(2)}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textTertiary(context),
                            ),
                          ),

                        const SizedBox(width: 12),

                        // Checkbox
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textTertiary(context)
                                      .withValues(alpha: 0.4),
                              width: 1.5,
                            ),
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.2)
                                : Colors.transparent,
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check,
                                  size: 13,
                                  color: AppColors.primary,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),

              // Split preview total
              if (_splitAmount > 0)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 18,
                        color: AppColors.textSecondary(context),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.tr(
                          'each_person_pays',
                          params: {
                            'amount': _splitAmount.toStringAsFixed(2),
                            'currency': symbol,
                          },
                        ),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // Submit
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: state.isLoading ? null : _submit,
                  child: state.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          context.tr(widget.expenseToEdit == null
                              ? 'add_expense'
                              : 'edit_expense'),
                          style: AppTextStyles.h3,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
