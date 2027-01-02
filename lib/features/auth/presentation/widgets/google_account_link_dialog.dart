import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';

class GoogleAccountLinkDialog extends ConsumerStatefulWidget {
  final String email;

  const GoogleAccountLinkDialog({
    super.key,
    required this.email,
  });

  @override
  ConsumerState<GoogleAccountLinkDialog> createState() =>
      _GoogleAccountLinkDialogState();
}

class _GoogleAccountLinkDialogState
    extends ConsumerState<GoogleAccountLinkDialog> {
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _error = context.tr('auth_password_required'));
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    await ref
        .read(authControllerProvider.notifier)
        .linkGoogleAccountWithPassword(password);

    if (!mounted) return;

    final authState = ref.read(authControllerProvider);
    if (authState.user != null) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _isLoading = false;
      _error = _messageFor(authState.error);
    });
  }

  String _messageFor(String? errorCode) {
    switch (errorCode) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'user-not-found':
        return context.tr('auth_error_invalid_credentials');
      case 'too-many-requests':
        return context.tr('auth_error_too_many_requests');
      case 'network-request-failed':
        return context.tr('auth_error_network');
      default:
        return context.tr('auth_error_generic');
    }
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
              Text(
                context.tr('auth_link_google_title'),
                style: AppTextStyles.h3.copyWith(color: onSurface),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                  'auth_link_google_body',
                  params: {'email': widget.email},
                ),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _passwordController,
                enabled: !_isLoading,
                obscureText: true,
                autofocus: true,
                textInputAction: TextInputAction.done,
                style: TextStyle(color: onSurface),
                decoration: InputDecoration(
                  labelText: context.tr('password'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  errorText: _error,
                ),
                onSubmitted: (_) {
                  if (!_isLoading) _submit();
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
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
                      : Text(context.tr('auth_link_google_confirm')),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        ref
                            .read(authControllerProvider.notifier)
                            .cancelGoogleAccountLink();
                        Navigator.of(context).pop(false);
                      },
                child: Text(context.tr('cancel')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
