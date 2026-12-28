import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/providers/place_search_provider.dart';
import '../../../../core/services/geocoding_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class LocationAutocompleteField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final ValueChanged<GeocodingResult> onPlaceSelected;
  final VoidCallback onManualEdit;
  final bool enabled;
  final String? labelText;
  final String? hintText;
  final FormFieldValidator<String>? validator;

  /// Solo ciudades y regiones; guarda una etiqueta corta "Ciudad, País".
  final bool citiesOnly;

  const LocationAutocompleteField({
    super.key,
    required this.controller,
    required this.onPlaceSelected,
    required this.onManualEdit,
    this.enabled = true,
    this.labelText,
    this.hintText,
    this.validator,
    this.citiesOnly = false,
  });

  @override
  ConsumerState<LocationAutocompleteField> createState() =>
      _LocationAutocompleteFieldState();
}

class _LocationAutocompleteFieldState
    extends ConsumerState<LocationAutocompleteField> {
  static const _debounceDuration = Duration(milliseconds: 450);
  static const _minQueryLength = 2;

  Timer? _debounce;
  int _requestId = 0;
  bool _isSearching = false;
  bool _suppressSearch = false;
  String? _statusMessage;
  List<GeocodingResult> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant LocationAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (_suppressSearch) return;
    widget.onManualEdit();
    _scheduleSearch(widget.controller.text);
  }

  void _scheduleSearch(String rawQuery) {
    _debounce?.cancel();
    final query = rawQuery.trim();

    if (query.length < _minQueryLength) {
      setState(() {
        _isSearching = false;
        _suggestions = const [];
        _statusMessage = null;
      });
      return;
    }

    final isOnline = ref.read(isOnlineProvider);
    if (!isOnline) {
      setState(() {
        _isSearching = false;
        _suggestions = const [];
        _statusMessage = context.tr('location_search_offline');
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _statusMessage = null;
    });

    _debounce = Timer(_debounceDuration, () => _search(query));
  }

  Future<void> _search(String query) async {
    final requestId = ++_requestId;

    try {
      final results = widget.citiesOnly
          ? await ref.read(citySearchServiceProvider).search(query)
          : await ref.read(placeSearchServiceProvider).search(query);
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _isSearching = false;
        _suggestions = results;
        _statusMessage =
            results.isEmpty ? context.tr('location_search_empty') : null;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isSearching = false;
        _suggestions = const [];
        _statusMessage = context.tr('location_search_error');
      });
    }
  }

  String _labelFor(GeocodingResult result) {
    if (!widget.citiesOnly) return result.displayName;
    final parts = result.displayName.split(',').map((p) => p.trim()).toList();
    return parts.length < 2 ? parts.first : '${parts.first}, ${parts.last}';
  }

  void _selectSuggestion(GeocodingResult result) {
    final label = _labelFor(result);
    _debounce?.cancel();
    _suppressSearch = true;
    widget.controller
      ..text = label
      ..selection = TextSelection.collapsed(offset: label.length);
    _suppressSearch = false;

    setState(() {
      _suggestions = const [];
      _statusMessage = null;
      _isSearching = false;
    });
    widget.onPlaceSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          decoration: InputDecoration(
            labelText: widget.labelText ?? context.tr('location_optional'),
            hintText: widget.hintText ?? context.tr('location_hint'),
            prefixIcon: const Icon(Icons.location_on),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          validator: widget.validator,
          textCapitalization: TextCapitalization.words,
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _statusMessage!,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textTertiary(context),
            ),
          ),
        ],
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Material(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(12),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: AppColors.dividerColor(context),
              ),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.place_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    suggestion.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  onTap: () => _selectSuggestion(suggestion),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
