import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/nickname.dart';
import '../providers/auth_provider.dart';

enum NicknameAvailability { idle, checking, available, taken, invalid }

class NicknameField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final String? currentUid;
  final String? currentNick;
  final bool dark;
  final ValueChanged<NicknameAvailability>? onAvailabilityChanged;
  final InputDecoration Function({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? helperText,
    String? errorText,
  })? decorationBuilder;

  const NicknameField({
    super.key,
    required this.controller,
    this.currentUid,
    this.currentNick,
    this.dark = true,
    this.onAvailabilityChanged,
    this.decorationBuilder,
  });

  @override
  ConsumerState<NicknameField> createState() => NicknameFieldState();
}

class NicknameFieldState extends ConsumerState<NicknameField> {
  Timer? _debounce;
  NicknameAvailability _availability = NicknameAvailability.idle;
  String? _formatError;
  int _checkId = 0;

  NicknameAvailability get availability => _availability;
  String? get formatError => _formatError;

  bool get isReady {
    final nick = Nickname.normalize(widget.controller.text);
    if (widget.currentNick != null &&
        nick == Nickname.normalize(widget.currentNick)) {
      return Nickname.isValid(nick);
    }
    return _availability == NicknameAvailability.available;
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    if (widget.controller.text.isNotEmpty) {
      _onChanged();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  String? localizedFormatError(String? code) {
    switch (code) {
      case 'required':
        return context.tr('nickname_required');
      case 'too_short':
        return context.tr('nickname_too_short');
      case 'too_long':
        return context.tr('nickname_too_long');
      case 'invalid_chars':
        return context.tr('nickname_invalid_chars');
      case 'edge_dot':
        return context.tr('nickname_edge_dot');
      case 'consecutive_dots':
        return context.tr('nickname_consecutive_dots');
      case 'reserved':
        return context.tr('nickname_reserved');
      default:
        return null;
    }
  }

  void _setAvailability(NicknameAvailability value) {
    if (_availability == value) return;
    setState(() => _availability = value);
    widget.onAvailabilityChanged?.call(value);
  }

  void _onChanged() {
    _debounce?.cancel();
    final raw = widget.controller.text;
    final nick = Nickname.normalize(raw);
    final error = raw.trim().isEmpty ? null : Nickname.validate(nick);

    setState(() => _formatError = error);

    if (raw.trim().isEmpty) {
      _setAvailability(NicknameAvailability.idle);
      return;
    }

    if (error != null) {
      _setAvailability(NicknameAvailability.invalid);
      return;
    }

    if (widget.currentNick != null &&
        nick == Nickname.normalize(widget.currentNick)) {
      _setAvailability(NicknameAvailability.available);
      return;
    }

    _setAvailability(NicknameAvailability.checking);
    final checkId = ++_checkId;
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _checkAvailability(nick, checkId);
    });
  }

  Future<void> _checkAvailability(String nick, int checkId) async {
    try {
      final available = await ref
          .read(authControllerProvider.notifier)
          .isNicknameAvailable(nick, currentUid: widget.currentUid);
      if (!mounted || checkId != _checkId) return;
      _setAvailability(
        available ? NicknameAvailability.available : NicknameAvailability.taken,
      );
    } catch (_) {
      if (!mounted || checkId != _checkId) return;
      _setAvailability(NicknameAvailability.idle);
    }
  }

  String? helperText() {
    switch (_availability) {
      case NicknameAvailability.checking:
        return context.tr('nickname_checking');
      case NicknameAvailability.available:
        return context.tr('nickname_available');
      case NicknameAvailability.taken:
        return context.tr('nickname_taken');
      case NicknameAvailability.invalid:
      case NicknameAvailability.idle:
        return context.tr('nickname_helper');
    }
  }

  @override
  Widget build(BuildContext context) {
    final errorText = localizedFormatError(_formatError) ??
        (_availability == NicknameAvailability.taken
            ? context.tr('nickname_taken')
            : null);

    Widget? suffix;
    switch (_availability) {
      case NicknameAvailability.checking:
        suffix = const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
        break;
      case NicknameAvailability.available:
        suffix = const Icon(Icons.check_circle_outline, color: AppColors.success);
        break;
      case NicknameAvailability.taken:
      case NicknameAvailability.invalid:
        suffix = const Icon(Icons.error_outline, color: AppColors.error);
        break;
      case NicknameAvailability.idle:
        suffix = null;
        break;
    }

    final decoration = widget.decorationBuilder?.call(
          label: context.tr('nickname'),
          icon: Icons.alternate_email,
          suffixIcon: suffix,
          helperText: errorText == null ? helperText() : null,
          errorText: errorText,
        ) ??
        InputDecoration(
          labelText: context.tr('nickname'),
          helperText: errorText == null ? helperText() : null,
          errorText: errorText,
          suffixIcon: suffix,
        );

    return TextFormField(
      key: const Key('nickname-field'),
      controller: widget.controller,
      style: widget.dark ? const TextStyle(color: Colors.white) : null,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.next,
      decoration: decoration,
    );
  }
}
