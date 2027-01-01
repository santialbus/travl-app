import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/providers/locale_provider.dart';
import '../../../../../core/localization/app_strings.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../auth/domain/entities/user_avatar.dart';
import '../../../../auth/presentation/widgets/nickname_field.dart';
import '../../../../../core/utils/nickname.dart';
import 'avatar_selection_sheet.dart';

void showProfileAvatarSheet(
  BuildContext context,
  WidgetRef ref,
  UserAvatar? currentAvatar,
) {
  final seeds = List.generate(
    8,
    (index) => '${DateTime.now().microsecondsSinceEpoch}-$index',
  );

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(24),
      ),
    ),
    builder: (context) => AvatarSelectionSheet(
      currentAvatar: currentAvatar,
      seeds: seeds,
    ),
  );
}

void showProfileSignOutDialog(BuildContext context, WidgetRef ref) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface(dialogContext),
      title: Text(
        ref.tr('sign_out'),
        style: AppTextStyles.h4,
      ),
      content: Text(ref.tr('confirm_sign_out')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(ref.tr('cancel')),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(dialogContext);
            await ref.read(authControllerProvider.notifier).signOut();
            if (context.mounted) {
              context.go('/auth');
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
          child: Text(ref.tr('sign_out')),
        ),
      ],
    ),
  );
}

void showProfileLanguageSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final current = ref.watch(appLanguageProvider);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Text(ref.tr('language'), style: AppTextStyles.h3),
                const SizedBox(height: 20),

                ...AppLanguage.values.map((lang) {
                  final isSelected = current == lang;
                  final label = switch (lang) {
                    AppLanguage.system =>
                      '${ref.tr('language_system')} (${_deviceLocaleName()})',
                    AppLanguage.en => '🇬🇧  ${ref.tr('language_english')}',
                    AppLanguage.es => '🇪🇸  ${ref.tr('language_spanish')}',
                    AppLanguage.de => '🇩🇪  ${ref.tr('language_german')}',
                    AppLanguage.fr => '🇫🇷  ${ref.tr('language_french')}',
                    AppLanguage.ja => '🇯🇵  ${ref.tr('language_japanese')}',
                  };

                  return InkWell(
                    onTap: () {
                      ref.read(appLanguageProvider.notifier).setLanguage(lang);
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(label, style: AppTextStyles.bodyMedium),
                          ),
                          if (isSelected)
                            Icon(Icons.check,
                                color: AppColors.primary, size: 20),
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
    ),
  );
}

const _currencies = {
  'EUR': '€',
  'USD': '\$',
  'GBP': '£',
  'JPY': '¥',
  'CNY': '¥',
};

void showProfileCurrencySheet(
  BuildContext context,
  WidgetRef ref,
  String currentCurrency,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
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
            Text(ref.tr('currency'), style: AppTextStyles.h3),
            const SizedBox(height: 20),
            ..._currencies.entries.map((entry) {
              final isSelected = currentCurrency == entry.key;

              return InkWell(
                onTap: () async {
                  final success = await ref
                      .read(authControllerProvider.notifier)
                      .updatePreferredCurrency(entry.key);

                  if (!context.mounted) return;

                  if (success) {
                    Navigator.pop(context);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          entry.value,
                          style: AppTextStyles.bodyMedium,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.key,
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
    ),
  );
}

String _deviceLocaleName() {
  return switch (
      WidgetsBinding.instance.platformDispatcher.locale.languageCode) {
    'es' => 'Español',
    'de' => 'Deutsch',
    'fr' => 'Français',
    'ja' => '日本語',
    _ => 'English',
  };
}

void showProfileEditNameDialog(
    BuildContext context, WidgetRef ref, String currentName) {
  final controller = TextEditingController(text: currentName);
  final formKey = GlobalKey<FormState>();

  showDialog(
    context: context,
    builder: (dialogContext) => Consumer(
      builder: (context, ref, _) {
        final authState = ref.watch(authControllerProvider);

        return AlertDialog(
          backgroundColor: AppColors.surface(context),
          title: Text(ref.tr('edit_name'), style: AppTextStyles.h4),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(labelText: ref.tr('name')),
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              validator: (v) => v == null || v.trim().isEmpty
                  ? ref.tr('name_required')
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(ref.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      final success = await ref
                          .read(authControllerProvider.notifier)
                          .updateDisplayName(controller.text.trim());

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? ref.tr('name_updated')
                              : ref.tr('failed_update_name')),
                          backgroundColor:
                              success ? AppColors.success : AppColors.error,
                        ),
                      );
                    },
              child: authState.isLoading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(ref.tr('save')),
            ),
          ],
        );
      },
    ),
  );
}

void showProfileEditNicknameDialog(
  BuildContext context,
  WidgetRef ref, {
  required String? currentNick,
  required String uid,
}) {
  final controller = TextEditingController(text: currentNick ?? '');
  final fieldKey = GlobalKey<NicknameFieldState>();

  showDialog(
    context: context,
    builder: (dialogContext) => Consumer(
      builder: (context, ref, _) {
        final authState = ref.watch(authControllerProvider);

        return AlertDialog(
          backgroundColor: AppColors.surface(context),
          title: Text(ref.tr('edit_nickname'), style: AppTextStyles.h4),
          content: NicknameField(
            key: fieldKey,
            controller: controller,
            currentUid: uid,
            currentNick: currentNick,
            dark: false,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(ref.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      final nick = Nickname.normalize(controller.text);
                      final formatError = Nickname.validate(nick);
                      if (formatError != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ref.tr('nickname_invalid_chars')),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }

                      final fieldState = fieldKey.currentState;
                      if (fieldState != null &&
                          fieldState.availability ==
                              NicknameAvailability.taken) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ref.tr('nickname_taken')),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }

                      final available = await ref
                          .read(authControllerProvider.notifier)
                          .isNicknameAvailable(nick, currentUid: uid);
                      if (!available) {
                        if (!dialogContext.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ref.tr('nickname_taken')),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }

                      final success = await ref
                          .read(authControllerProvider.notifier)
                          .updateNickname(nick);

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? ref.tr('nickname_updated')
                              : ref.tr('failed_update_nickname')),
                          backgroundColor:
                              success ? AppColors.success : AppColors.error,
                        ),
                      );
                    },
              child: authState.isLoading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(ref.tr('save')),
            ),
          ],
        );
      },
    ),
  );
}

void showProfileChangePasswordDialog(BuildContext context, WidgetRef ref) {
  final formKey = GlobalKey<FormState>();
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  showDialog(
    context: context,
    builder: (dialogContext) => Consumer(
      builder: (context, ref, _) {
        final authState = ref.watch(authControllerProvider);

        return AlertDialog(
          backgroundColor: AppColors.surface(context),
          title: Text(ref.tr('change_password'), style: AppTextStyles.h4),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentPasswordController,
                  decoration:
                      InputDecoration(labelText: ref.tr('current_password')),
                  obscureText: true,
                  autofocus: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return ref.tr('required');
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newPasswordController,
                  decoration:
                      InputDecoration(labelText: ref.tr('new_password')),
                  obscureText: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return ref.tr('required');
                    if (v.length < 6) return ref.tr('min_6_chars');
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmPasswordController,
                  decoration:
                      InputDecoration(labelText: ref.tr('confirm_password')),
                  obscureText: true,
                  validator: (v) {
                    if (v != newPasswordController.text)
                      return ref.tr('passwords_no_match');
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(ref.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: authState.isLoading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      final success = await ref
                          .read(authControllerProvider.notifier)
                          .updatePassword(
                            currentPasswordController.text,
                            newPasswordController.text,
                          );

                      if (!dialogContext.mounted) return;

                      final updatedState = ref.read(authControllerProvider);

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? ref.tr('password_updated')
                              : ref.tr('failed_update_password')),
                          backgroundColor:
                              success ? AppColors.success : AppColors.error,
                        ),
                      );
                    },
              child: authState.isLoading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(ref.tr('save')),
            ),
          ],
        );
      },
    ),
  );
}
