import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Warm paper-styled elevated search bar with animated focus border/glow and
/// smooth animated clear button visibility.
class AnimatedSearchBar extends StatefulWidget {
  const AnimatedSearchBar({
    super.key,
    this.controller,
    required this.onChanged,
    this.onClear,
    this.hintText,
  });

  final TextEditingController? controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final String? hintText;

  @override
  State<AnimatedSearchBar> createState() => _AnimatedSearchBarState();
}

class _AnimatedSearchBarState extends State<AnimatedSearchBar> {
  TextEditingController? _internalController;
  late TextEditingController _effectiveController;
  late final FocusNode _focusNode;
  bool _isFocused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
    _attachController(widget.controller);
  }

  @override
  void didUpdateWidget(covariant AnimatedSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detachController();
      _attachController(widget.controller);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _detachController();
    super.dispose();
  }

  void _attachController(TextEditingController? externalController) {
    if (externalController != null) {
      _effectiveController = externalController;
    } else {
      _internalController = TextEditingController();
      _effectiveController = _internalController!;
    }
    _hasText = _effectiveController.text.isNotEmpty;
    _effectiveController.addListener(_handleTextChange);
  }

  void _detachController() {
    _effectiveController.removeListener(_handleTextChange);
    _internalController?.dispose();
    _internalController = null;
  }

  void _handleFocusChange() {
    if (mounted && _isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  void _handleTextChange() {
    final nonEmpty = _effectiveController.text.isNotEmpty;
    if (mounted && _hasText != nonEmpty) {
      setState(() => _hasText = nonEmpty);
    }
  }

  void _handleClear() {
    _effectiveController.clear();
    widget.onChanged('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    final borderColor =
        _isFocused ? palette.espressoBrown : palette.parchmentBorder;
    final iconColor = _isFocused ? palette.espressoBrown : palette.mutedSepia;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
        border: Border.all(
          color: borderColor,
          width: _isFocused ? 1.6 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: _isFocused
                ? palette.espressoBrown.withValues(alpha: 0.12)
                : palette.warmShadow,
            blurRadius: _isFocused ? 18 : 12,
            offset: Offset(0, _isFocused ? 6 : 4),
          ),
          BoxShadow(
            color: _isFocused
                ? palette.honeyGold.withValues(alpha: 0.14)
                : palette.honeyGold.withValues(alpha: 0),
            blurRadius: _isFocused ? 10 : 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.magnifyingGlass,
            size: 20,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _effectiveController,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              maxLines: 1,
              cursorColor: palette.espressoBrown,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.deepInk,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                hintText: widget.hintText ?? l10n.catalogSearchHint,
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.mutedSepia.withValues(alpha: 0.72),
                ),
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: _hasText ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: AnimatedScale(
              scale: _hasText ? 1.0 : 0.65,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: ExcludeSemantics(
                excluding: !_hasText,
                child: IgnorePointer(
                  ignoring: !_hasText,
                  child: IconButton(
                    onPressed: _handleClear,
                    tooltip: l10n.catalogClearSearch,
                    visualDensity: VisualDensity.compact,
                    splashRadius: 18,
                    icon: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: palette.softBeige,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsRegular.x,
                        size: 13,
                        color: palette.espressoBrown,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
