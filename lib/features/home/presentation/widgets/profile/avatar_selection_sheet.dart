import 'dart:ui' as dart;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/localization/app_strings.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../auth/domain/entities/user_avatar.dart';
import '../../../../trip/presentation/providers/user_avatar_provider.dart';
import 'dicebear_avatar.dart';

class AvatarSelectionSheet extends ConsumerStatefulWidget {
  final UserAvatar? currentAvatar;
  final List<String> seeds;

  const AvatarSelectionSheet({
    required this.currentAvatar,
    required this.seeds,
  });

  @override
  ConsumerState<AvatarSelectionSheet> createState() =>
      AvatarSelectionSheetState();
}

class AvatarSelectionSheetState extends ConsumerState<AvatarSelectionSheet> {
  late List<String> _seeds;
  String? _selectedSeed;
  late String _selectedBackground;

  final List<String> _backgroundColors = [
    'b6e3f4',
    'c0aede',
    'ffd5dc',
    'ffdfbf',
    'd1f4c4',
    'ffe8a3',
    'd9d9d9',
    'bde0fe',
  ];

  @override
  void initState() {
    super.initState();

    _seeds = [
      if (widget.currentAvatar != null) widget.currentAvatar!.seed,
      ...widget.seeds.where(
        (seed) => seed != widget.currentAvatar?.seed,
      ),
    ];

    _selectedSeed = widget.currentAvatar?.seed;
    _selectedBackground =
        widget.currentAvatar?.backgroundColor ?? _backgroundColors.first;
  }

  void _generateNewAvatars() {
    setState(() {
      _seeds = List.generate(
        8,
        (index) => '${DateTime.now().microsecondsSinceEpoch}-$index',
      );
      _selectedSeed = null;
    });
  }

  void _selectAvatar(String seed) {
    setState(() {
      _selectedSeed = seed;
    });
  }

  void _selectBackground(String color) {
    setState(() {
      _selectedBackground = color;
    });
  }

  Future<void> _saveAvatar() async {
    if (_selectedSeed == null) return;

    final success =
        await ref.read(authControllerProvider.notifier).updateAvatar(
              UserAvatar(
                style: UserAvatarStyle.avataaars,
                seed: _selectedSeed!,
                backgroundColor: _selectedBackground,
              ),
            );

    if (!mounted) return;

    if (success) {
      ref.invalidate(authStateProvider);
      ref.invalidate(userAvatarProvider);
      Navigator.pop(context);
    }
  }

  Future<void> _removeAvatar() async {
    final success =
        await ref.read(authControllerProvider.notifier).updateAvatar(null);

    if (!mounted) return;

    if (success) {
      ref.invalidate(authStateProvider);
      ref.invalidate(userAvatarProvider);
      Navigator.pop(context);
    }
  }

  dart.Color _avatarBackgroundColor(String hex) {
    return dart.Color(int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    final previewSeed = _selectedSeed ?? _seeds.first;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textTertiary(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            Text(
              ref.tr('choose_avatar'),
              style: AppTextStyles.h3,
            ),

            const SizedBox(height: 20),

            // Preview
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Container(
                key: ValueKey('$previewSeed-$_selectedBackground'),
                width: 120,
                height: 120,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary,
                    width: 3,
                  ),
                ),
                child: DiceBearAvatar(
                  seed: previewSeed,
                  backgroundColor: _selectedBackground,
                  size: 112,
                ),
              ),
            ),

            const SizedBox(height: 24),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _seeds.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
              ),
              itemBuilder: (context, index) {
                final seed = _seeds[index];
                final isSelected = seed == _selectedSeed;

                return InkWell(
                  onTap: authState.isLoading ? null : () => _selectAvatar(seed),
                  borderRadius: BorderRadius.circular(50),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            isSelected ? AppColors.primary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: DiceBearAvatar(
                      seed: seed,
                      backgroundColor: _selectedBackground,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                ref.tr('generate_new_avatar'),
                style: AppTextStyles.bodyMedium,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _backgroundColors.map((color) {
                final isSelected = color == _selectedBackground;

                return GestureDetector(
                  onTap: authState.isLoading
                      ? null
                      : () => _selectBackground(color),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _avatarBackgroundColor(color),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            isSelected ? AppColors.primary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check,
                            size: 18,
                            color: Colors.black54,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: authState.isLoading ? null : _generateNewAvatars,
              icon: const Icon(Icons.refresh),
              label: Text(ref.tr('avatar_background')),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _selectedSeed == null || authState.isLoading
                    ? null
                    : _saveAvatar,
                child: authState.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(ref.tr('save')),
              ),
            ),

            if (widget.currentAvatar != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: authState.isLoading ? null : _removeAvatar,
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                label: Text(
                  ref.tr('remove_avatar'),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
