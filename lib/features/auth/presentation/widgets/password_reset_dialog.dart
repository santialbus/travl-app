import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/nickname.dart';
import '../../../../core/utils/validators.dart';
import '../providers/auth_provider.dart';

class PasswordResetDialog extends ConsumerStatefulWidget {
  final String initialEmail;

  const PasswordResetDialog({
    super.key,
    required this.initialEmail,
  });

  @override
  ConsumerState<PasswordResetDialog> createState() =>
      _PasswordResetDialogState();
}

class _PasswordResetDialogState extends ConsumerState<PasswordResetDialog> {
  late final TextEditingController _emailController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    final identifier = LoginIdentifier.parse(_emailController.text);

    if (identifier.value.isEmpty) {
      _showError(context.tr('auth_login_required'));
      return;
    }

    if (identifier.isEmail) {
      final emailError = Validators.email(
        identifier.value,
        requiredMessage: context.tr('auth_email_required'),
        invalidMessage: context.tr('auth_reset_email_invalid'),
      );

      if (emailError != null) {
        _showError(emailError);
        return;
      }
    } else if (!Nickname.isValid(identifier.value)) {
      _showError(context.tr('nickname_invalid_chars'));
      return;
    }

    setState(() => _isLoading = true);

    final success = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordResetEmail(_emailController.text.trim());

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      _showError(context.tr('auth_reset_email_error'));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final onSurface = theme.colorScheme.onSurface;

    return Dialog(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('auth_reset_password_title'),
                      style: AppTextStyles.h3.copyWith(color: onSurface),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: onSurface),
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(false),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('auth_reset_password_description'),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _emailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                style: TextStyle(color: onSurface),
                decoration: InputDecoration(
                  labelText: context.tr('email_or_nickname'),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                onSubmitted: (_) {
                  if (!_isLoading) {
                    _sendResetEmail();
                  }
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendResetEmail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(context.tr('auth_send_reset_email')),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed:
                    _isLoading ? null : () => Navigator.of(context).pop(false),
                child: Text(context.tr('auth_back_to_login')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
