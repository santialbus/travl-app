import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/theme_provider.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'profile/profile_actions.dart';
import 'profile/profile_header.dart';
import 'profile/profile_settings.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);
    final currentLanguage = ref.watch(appLanguageProvider);
    final currentCurrency = authAsync.valueOrNull?.preferredCurrency ?? 'EUR';

    final languageLabel = switch (currentLanguage) {
      AppLanguage.system => ref.tr('language_system'),
      AppLanguage.en => '🇬🇧  ${ref.tr('language_english')}',
      AppLanguage.es => '🇪🇸  ${ref.tr('language_spanish')}',
      AppLanguage.de => '🇩🇪  ${ref.tr('language_german')}',
      AppLanguage.fr => '🇫🇷  ${ref.tr('language_french')}',
      AppLanguage.ja => '🇯🇵  ${ref.tr('language_japanese')}',
    };

    return authAsync.when(
      data: (user) {
        if (user == null) return const SizedBox.shrink();

        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ProfileHeader(
                    name: user.name,
                    email: user.email,
                    nickname: user.nickname,
                    photoUrl: user.photoUrl,
                    avatar: user.avatar,
                    onAvatarTap: () =>
                        showProfileAvatarSheet(context, ref, user.avatar),
                  ),
                  ProfileSectionTitle(title: ref.tr('account')),
                  ProfileSettingsItem(
                    icon: Icons.person_outline,
                    title: ref.tr('name'),
                    value: user.name,
                    onTap: () =>
                        showProfileEditNameDialog(context, ref, user.name),
                  ),
                  ProfileSettingsItem(
                    icon: Icons.alternate_email,
                    title: ref.tr('nickname'),
                    value: user.nickname == null || user.nickname!.isEmpty
                        ? null
                        : '@${user.nickname}',
                    onTap: () => showProfileEditNicknameDialog(
                      context,
                      ref,
                      currentNick: user.nickname,
                      uid: user.id,
                    ),
                  ),
                  ProfileSettingsItem(
                    icon: Icons.email_outlined,
                    title: ref.tr('email'),
                    value: user.email,
                    onTap: null,
                  ),
                  ProfileSettingsItem(
                    icon: Icons.lock_outline,
                    title: ref.tr('change_password'),
                    onTap: () => showProfileChangePasswordDialog(context, ref),
                  ),
                  const SizedBox(height: 8),
                  ProfileSectionTitle(title: ref.tr('preferences')),
                  ProfileSettingsItem(
                    icon: Icons.language_outlined,
                    title: ref.tr('language'),
                    value: languageLabel,
                    onTap: () => showProfileLanguageSheet(context, ref),
                  ),
                  ProfileSettingsItem(
                    icon: Icons.currency_exchange_outlined,
                    title: ref.tr('currency'),
                    value: currentCurrency,
                    onTap: () => showProfileCurrencySheet(
                      context,
                      ref,
                      currentCurrency,
                    ),
                  ),
                  Consumer(
                    builder: (context, ref, _) {
                      final themeMode = ref.watch(themeModeProvider);
                      final isDark = themeMode == AppThemeMode.dark ||
                          (themeMode == AppThemeMode.system &&
                              MediaQuery.of(context).platformBrightness ==
                                  Brightness.dark);

                      return ProfileSettingsToggle(
                        icon: Icons.dark_mode_outlined,
                        title: ref.tr('dark_mode'),
                        value: isDark,
                        onChanged: (_) =>
                            ref.read(themeModeProvider.notifier).toggle(),
                      );
                    },
                  ),
                  ProfileSectionTitle(title: ref.tr('sign_out')),
                  const SizedBox(height: 8),
                  ProfileSignOutItem(
                    title: ref.tr('sign_out'),
                    onTap: () => showProfileSignOutDialog(context, ref),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
