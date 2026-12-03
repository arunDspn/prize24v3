import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_text_field_config.dart';
import 'package:p24_ui_kit/src/extensions/extensions.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_typography_extension.dart';
import 'package:p24_ui_kit/src/utilities/debouncer.dart';
import 'package:p24_ui_kit/src/utilities/haptic_trigger.dart';

export 'package:p24_ui_kit/src/components/atoms/inputs/p24_text_field_config.dart'
    show P24TextFieldSize, P24TextFieldVariant;

/// A customizable text field with external label following the design system.
///
/// Supports multiple variants, sizes, and validation states with haptic
/// feedback and shake animation on errors.
///
/// ```dart
/// P24TextField(
///   label: 'Email',
///   hint: 'Enter your email',
///   variant: P24TextFieldVariant.bordered,
/// )
/// ```
class const P24TextField({
  /// Text editing controller.
  final TextEditingController? controller,

  /// Focus node for the input.
  final FocusNode? focusNode,

  /// External label displayed above the input.
  final String? label,

  /// Placeholder text when input is empty.
  final String? hint,

  /// Helper text displayed below the input.
  final String? helperText,

  /// Error text displayed below the input (overrides helperText).
  final String? errorText,

  /// The visual variant of the input.
  final P24TextFieldVariant variant = P24TextFieldVariant.bordered,

  /// The size preset of the input.
  final P24TextFieldSize size = P24TextFieldSize.md,

  /// Icon displayed at the start of the input.
  final Widget? prefixIcon,

  /// Icon displayed at the end of the input.
  final Widget? suffixIcon,

  /// Whether to obscure the text (for passwords).
  final bool obscureText = false,

  /// Whether the input is enabled.
  final bool enabled = true,

  /// Whether the input is read-only.
  final bool readOnly = false,

  /// Maximum number of lines.
  final int? maxLines = 1,

  /// Minimum number of lines.
  final int? minLines,

  /// Maximum character length.
  final int? maxLength,

  /// Keyboard type.
  final TextInputType? keyboardType,

  /// Text input action.
  final TextInputAction? textInputAction,

  /// Input formatters.
  final List<TextInputFormatter>? inputFormatters,

  /// Callback when text changes.
  final ValueChanged<String>? onChanged,

  /// Callback when submitted.
  final ValueChanged<String>? onSubmitted,

  /// Callback when tapped.
  final VoidCallback? onTap,

  /// Whether to autofocus.
  final bool autofocus = false,

  /// Whether to autocorrect.
  final bool autocorrect = true,

  /// Text capitalization behavior.
  final TextCapitalization textCapitalization = TextCapitalization.none,

  /// Whether the field is required (shows asterisk in label).
  final bool isRequired = false,

  /// Whether to provide haptic feedback on error.
  final bool enableHapticFeedback = true,

  /// Whether to shake the field on error.
  final bool enableShakeOnError = true,
  super.key,
}) extends StatefulWidget {
  /// Creates an [P24TextField].
  this;

  @override
  State<P24TextField> createState() => _P24TextFieldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<TextEditingController?>('controller', controller),
      )
      ..add(DiagnosticsProperty<FocusNode?>('focusNode', focusNode))
      ..add(StringProperty('label', label))
      ..add(StringProperty('hint', hint))
      ..add(StringProperty('helperText', helperText))
      ..add(StringProperty('errorText', errorText))
      ..add(EnumProperty<P24TextFieldVariant>('variant', variant))
      ..add(EnumProperty<P24TextFieldSize>('size', size))
      ..add(DiagnosticsProperty<bool>('obscureText', obscureText))
      ..add(DiagnosticsProperty<bool>('enabled', enabled))
      ..add(DiagnosticsProperty<bool>('readOnly', readOnly))
      ..add(IntProperty('maxLines', maxLines))
      ..add(IntProperty('minLines', minLines))
      ..add(IntProperty('maxLength', maxLength))
      ..add(DiagnosticsProperty<TextInputType?>('keyboardType', keyboardType))
      ..add(EnumProperty<TextInputAction?>('textInputAction', textInputAction))
      ..add(DiagnosticsProperty<bool>('autofocus', autofocus))
      ..add(DiagnosticsProperty<bool>('autocorrect', autocorrect))
      ..add(
        EnumProperty<TextCapitalization>(
          'textCapitalization',
          textCapitalization,
        ),
      )
      ..add(DiagnosticsProperty<bool>('isRequired', isRequired))
      ..add(
        DiagnosticsProperty<bool>('enableHapticFeedback', enableHapticFeedback),
      )
      ..add(DiagnosticsProperty<bool>('enableShakeOnError', enableShakeOnError))
      ..add(
        ObjectFlagProperty<ValueChanged<String>?>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>?>.has(
          'onSubmitted',
          onSubmitted,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback?>.has('onTap', onTap))
      ..add(
        IterableProperty<TextInputFormatter>(
          'inputFormatters',
          inputFormatters,
        ),
      );
  }
}

class _P24TextFieldState()
    extends State<P24TextField>
    with SingleTickerProviderStateMixin {
  late FocusNode _focusNode;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  bool _isFocused = false;
  String? _previousErrorText;

  /// Debouncer for error feedback to prevent rapid haptic calls.
  final _errorFeedbackDebouncer = Debouncer(milliseconds: 300);

  bool get _hasError =>
      widget.errorText != null && widget.errorText!.isNotEmpty;

  P24TextFieldState get _fieldState {
    if (!widget.enabled) return P24TextFieldState.disabled;
    if (_hasError) return P24TextFieldState.error;
    if (_isFocused) return P24TextFieldState.focused;
    return P24TextFieldState.normal;
  }

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
    _previousErrorText = widget.errorText;

    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _shakeAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 0, end: -10), weight: 1),
          TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 10, end: -10), weight: 2),
          TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 2),
          TweenSequenceItem(tween: Tween(begin: 10, end: 0), weight: 1),
        ]).animate(
          CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
        );
  }

  @override
  void didUpdateWidget(P24TextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Handle focus node change
    if (widget.focusNode != oldWidget.focusNode) {
      _focusNode.removeListener(_handleFocusChange);
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_handleFocusChange);
    }

    // Trigger shake and haptic feedback when error appears
    if (_hasError && _previousErrorText != widget.errorText) {
      _triggerErrorFeedback();
    }
    _previousErrorText = widget.errorText;
  }

  @override
  void dispose() {
    _errorFeedbackDebouncer.dispose();
    if (widget.focusNode == null) {
      _focusNode.dispose();
    } else {
      _focusNode.removeListener(_handleFocusChange);
    }
    _shakeController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  void _triggerErrorFeedback() {
    _errorFeedbackDebouncer.run(_executeErrorFeedback);
  }

  Future<void> _executeErrorFeedback() async {
    if (!mounted) return;

    if (widget.enableHapticFeedback) triggerHaptic(HapticsType.error);
    if (widget.enableShakeOnError && mounted) {
      _shakeController.reset();
      await _shakeController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final typography = context.typography;
    final colors = context.colors;
    final radius = context.radius;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          _P24TextFieldLabel(
            label: widget.label!,
            isRequired: widget.isRequired,
            state: _fieldState,
            typography: typography,
            colors: colors,
            spacing: spacing,
          ),
          SizedBox(height: spacing.xs),
        ],
        AnimatedBuilder(
          animation: _shakeAnimation,
          builder: (context, child) => Transform.translate(
            offset: Offset(_shakeAnimation.value, 0),
            child: child,
          ),
          child: _P24TextFieldInput(
            controller: widget.controller,
            focusNode: _focusNode,
            hint: widget.hint,
            variant: widget.variant,
            size: widget.size,
            state: _fieldState,
            prefixIcon: widget.prefixIcon,
            suffixIcon: widget.suffixIcon,
            obscureText: widget.obscureText,
            enabled: widget.enabled,
            readOnly: widget.readOnly,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            maxLength: widget.maxLength,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            inputFormatters: widget.inputFormatters,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            onTap: widget.onTap,
            autofocus: widget.autofocus,
            autocorrect: widget.autocorrect,
            textCapitalization: widget.textCapitalization,
            isFocused: _isFocused,
            spacing: spacing,
            typography: typography,
            colors: colors,
            radius: radius,
          ),
        ),
        // Animated helper/error text
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: _hasError || widget.helperText != null
              ? Padding(
                  padding: EdgeInsets.only(top: spacing.xs),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, -0.3),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _P24TextFieldHelper(
                      key: ValueKey(_hasError ? 'error' : 'helper'),
                      text: _hasError ? widget.errorText! : widget.helperText!,
                      isError: _hasError,
                      typography: typography,
                      colors: colors,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Internal widget for the text field label.
class const _P24TextFieldLabel({
  required final String label,
  required final bool isRequired,
  required final P24TextFieldState state,
  required final P24TypographyExtension typography,
  required final P24ColorExtension colors,
  required final P24SpacingExtension spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: typography.label.caption.copyWith(
          color: state.labelColor(colors),
          fontWeight: FontWeight.w500,
        ),
      ),
      if (isRequired) ...[
        SizedBox(width: spacing.xxs),
        Text(
          '*',
          style: typography.label.caption.copyWith(
            color: colors.foreground.error,
          ),
        ),
      ],
    ],
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(DiagnosticsProperty<bool>('isRequired', isRequired))
      ..add(EnumProperty<P24TextFieldState>('state', state))
      ..add(
        DiagnosticsProperty<P24TypographyExtension>('typography', typography),
      )
      ..add(DiagnosticsProperty<P24ColorExtension>('colors', colors))
      ..add(DiagnosticsProperty<P24SpacingExtension>('spacing', spacing));
  }
}

/// Internal widget for the text field input.
class const _P24TextFieldInput({
  required final P24TextFieldVariant variant,
  required final P24TextFieldSize size,
  required final P24TextFieldState state,
  required final bool isFocused,
  required final P24SpacingExtension spacing,
  required final P24TypographyExtension typography,
  required final P24ColorExtension colors,
  required final P24RadiusExtension radius,
  final TextEditingController? controller,
  final FocusNode? focusNode,
  final String? hint,
  final Widget? prefixIcon,
  final Widget? suffixIcon,
  final bool obscureText = false,
  final bool enabled = true,
  final bool readOnly = false,
  final int? maxLines = 1,
  final int? minLines,
  final int? maxLength,
  final TextInputType? keyboardType,
  final TextInputAction? textInputAction,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final VoidCallback? onTap,
  final bool autofocus = false,
  final bool autocorrect = true,
  final TextCapitalization textCapitalization = TextCapitalization.none,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final textStyle = size
        .textStyle(typography)
        .copyWith(color: state.textColor(colors));

    final showFill = !variant.showFillOnFocusOnly || isFocused;

    return SizedBox(
      height: size.height,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: textStyle.copyWith(color: colors.foreground.muted),
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          contentPadding: size.contentPadding(spacing),
          filled: showFill,
          fillColor: state.fillColor(colors, isEnabled: enabled),
          border: variant.resolveBorder(
            radius: radius,
            color: state.borderColor(colors),
            isFocused: isFocused,
          ),
          enabledBorder: variant.resolveBorder(
            radius: radius,
            color: state == P24TextFieldState.error
                ? P24TextFieldState.error.borderColor(colors)
                : P24TextFieldState.normal.borderColor(colors),
            isFocused: false,
          ),
          focusedBorder: variant.resolveBorder(
            radius: radius,
            color: state == P24TextFieldState.error
                ? P24TextFieldState.error.borderColor(colors)
                : P24TextFieldState.focused.borderColor(colors),
            isFocused: true,
          ),
          errorBorder: variant.resolveBorder(
            radius: radius,
            color: P24TextFieldState.error.borderColor(colors),
            isFocused: false,
          ),
          focusedErrorBorder: variant.resolveBorder(
            radius: radius,
            color: P24TextFieldState.error.borderColor(colors),
            isFocused: true,
          ),
          disabledBorder: variant.resolveBorder(
            radius: radius,
            color: P24TextFieldState.disabled.borderColor(colors),
            isFocused: false,
          ),
          counterText: '',
        ),
        obscureText: obscureText,
        enabled: enabled,
        readOnly: readOnly,
        maxLines: maxLines,
        minLines: minLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onTap: onTap,
        autofocus: autofocus,
        autocorrect: autocorrect,
        textCapitalization: textCapitalization,
        style: textStyle,
        cursorColor: colors.action.primary.active,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<TextEditingController?>('controller', controller),
      )
      ..add(DiagnosticsProperty<FocusNode?>('focusNode', focusNode))
      ..add(StringProperty('hint', hint))
      ..add(EnumProperty<P24TextFieldVariant>('variant', variant))
      ..add(EnumProperty<P24TextFieldSize>('size', size))
      ..add(EnumProperty<P24TextFieldState>('state', state))
      ..add(DiagnosticsProperty<bool>('isFocused', isFocused))
      ..add(DiagnosticsProperty<bool>('obscureText', obscureText))
      ..add(DiagnosticsProperty<bool>('enabled', enabled))
      ..add(DiagnosticsProperty<bool>('readOnly', readOnly))
      ..add(IntProperty('maxLines', maxLines))
      ..add(IntProperty('minLines', minLines))
      ..add(IntProperty('maxLength', maxLength))
      ..add(DiagnosticsProperty<TextInputType?>('keyboardType', keyboardType))
      ..add(EnumProperty<TextInputAction?>('textInputAction', textInputAction))
      ..add(
        IterableProperty<TextInputFormatter>(
          'inputFormatters',
          inputFormatters,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>?>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>?>.has(
          'onSubmitted',
          onSubmitted,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback?>.has('onTap', onTap))
      ..add(DiagnosticsProperty<bool>('autofocus', autofocus))
      ..add(DiagnosticsProperty<bool>('autocorrect', autocorrect))
      ..add(
        EnumProperty<TextCapitalization>(
          'textCapitalization',
          textCapitalization,
        ),
      )
      ..add(DiagnosticsProperty<P24SpacingExtension>('spacing', spacing))
      ..add(
        DiagnosticsProperty<P24TypographyExtension>('typography', typography),
      )
      ..add(DiagnosticsProperty<P24ColorExtension>('colors', colors))
      ..add(DiagnosticsProperty<P24RadiusExtension>('radius', radius));
  }
}

/// Internal widget for helper/error text.
class const _P24TextFieldHelper({
  required final String text,
  required final bool isError,
  required final P24TypographyExtension typography,
  required final P24ColorExtension colors,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: typography.label.caption.copyWith(
      color: isError ? colors.foreground.error : colors.foreground.subtle,
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('text', text))
      ..add(DiagnosticsProperty<bool>('isError', isError))
      ..add(
        DiagnosticsProperty<P24TypographyExtension>('typography', typography),
      )
      ..add(DiagnosticsProperty<P24ColorExtension>('colors', colors));
  }
}
