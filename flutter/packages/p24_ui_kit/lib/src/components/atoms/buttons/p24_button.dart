import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/components/atoms/buttons/p24_button_config.dart';
import 'package:p24_ui_kit/src/extensions/extensions.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/utilities/haptic_trigger.dart';

export 'package:p24_ui_kit/src/components/atoms/buttons/p24_button_config.dart'
    show P24ButtonColor, P24ButtonSize, P24ButtonStyle;

/// A customizable button component following the design system.
///
/// Supports multiple styles, color variants, sizes, states, debounce,
/// and haptic feedback on press.
///
/// ```dart
/// P24Button(
///   label: 'Submit',
///   onPressed: () {},
///   style: P24ButtonStyle.filled,
///   color: P24ButtonColor.primary,
///   size: P24ButtonSize.md,
///   debounceDuration: Duration(milliseconds: 300),
/// )
/// ```
class const P24Button({
  /// The button label text.
  required final String label,

  /// Callback when the button is pressed.
  final VoidCallback? onPressed,

  /// The visual style of the button (filled, outlined, text, ghost).
  final P24ButtonStyle style = P24ButtonStyle.filled,

  /// The color variant of the button (primary, secondary, destructive, success).
  final P24ButtonColor color = P24ButtonColor.primary,

  /// The size preset of the button.
  final P24ButtonSize size = P24ButtonSize.md,

  /// Optional icon displayed before the label.
  final IconData? leadingIcon,

  /// Optional icon displayed after the label.
  final IconData? trailingIcon,

  /// Whether to show a loading indicator.
  final bool isLoading = false,

  /// Whether the button should expand to fill available width.
  final bool isExpanded = false,

  /// Whether to provide haptic feedback on press.
  final bool enableHapticFeedback = true,

  /// Duration to debounce rapid button presses.
  ///
  /// Set to [Duration.zero] to disable debouncing.
  final Duration debounceDuration = const Duration(milliseconds: 300),
  super.key,
}) extends StatefulWidget {
  /// Creates an [P24Button].
  this;

  @override
  State<P24Button> createState() => _P24ButtonState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(EnumProperty<P24ButtonStyle>('style', style))
      ..add(EnumProperty<P24ButtonColor>('color', color))
      ..add(EnumProperty<P24ButtonSize>('size', size))
      ..add(DiagnosticsProperty<IconData?>('leadingIcon', leadingIcon))
      ..add(DiagnosticsProperty<IconData?>('trailingIcon', trailingIcon))
      ..add(DiagnosticsProperty<bool>('isLoading', isLoading))
      ..add(DiagnosticsProperty<bool>('isExpanded', isExpanded))
      ..add(
        DiagnosticsProperty<bool>('enableHapticFeedback', enableHapticFeedback),
      )
      ..add(DiagnosticsProperty<Duration>('debounceDuration', debounceDuration))
      ..add(ObjectFlagProperty<VoidCallback?>.has('onPressed', onPressed));
  }
}

class _P24ButtonState() extends State<P24Button> {
  Timer? _debounceTimer;
  bool _isDebouncing = false;

  bool get _isEnabled =>
      widget.onPressed != null && !widget.isLoading && !_isDebouncing;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _handlePressed() {
    if (!_isEnabled) return;

    widget.onPressed?.call();
    if (widget.enableHapticFeedback) triggerHaptic(HapticsType.light);

    if (widget.debounceDuration > Duration.zero) {
      setState(() => _isDebouncing = true);
      _debounceTimer?.cancel();
      _debounceTimer = Timer(widget.debounceDuration, () {
        if (mounted) {
          setState(() => _isDebouncing = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final radius = context.radius;
    final typography = context.typography;

    final buttonStyle = _buildButtonStyle(colors, spacing, radius);
    final textStyle = widget.size.textStyle(typography);

    final child = _P24ButtonContent(
      isLoading: widget.isLoading,
      leadingIcon: widget.leadingIcon,
      trailingIcon: widget.trailingIcon,
      label: widget.label,
      textStyle: textStyle,
      iconSize: widget.size.iconSize,
      loadingColor: widget.style.foregroundColor(colors, widget.color),
      spacing: spacing,
    );

    final button = switch (widget.style) {
      P24ButtonStyle.filled => FilledButton(
        onPressed: _isEnabled ? _handlePressed : null,
        style: buttonStyle,
        child: child,
      ),
      P24ButtonStyle.outlined => OutlinedButton(
        onPressed: _isEnabled ? _handlePressed : null,
        style: buttonStyle,
        child: child,
      ),
      P24ButtonStyle.text || P24ButtonStyle.ghost => TextButton(
        onPressed: _isEnabled ? _handlePressed : null,
        style: buttonStyle,
        child: child,
      ),
    };

    if (widget.isExpanded) {
      return SizedBox(width: double.infinity, child: button);
    }

    return button;
  }

  ButtonStyle _buildButtonStyle(
    P24ColorExtension colors,
    P24SpacingExtension spacing,
    P24RadiusExtension radius,
  ) {
    final borderRadius = widget.size.borderRadius(radius);

    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            widget.style.resolveBackgroundColor(states, colors, widget.color),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            widget.style.resolveForegroundColor(states, colors, widget.color),
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (states) =>
            widget.style.resolveForegroundColor(states, colors, widget.color),
      ),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return colors.action.primary.active.withValues(alpha: 0.1);
        }
        if (states.contains(WidgetState.hovered)) {
          return colors.action.primary.active.withValues(alpha: 0.05);
        }
        return Colors.transparent;
      }),
      side: widget.style.isOutlined
          ? WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color:
                    widget.style.resolveBorderColor(
                      states,
                      colors,
                      widget.color,
                    ) ??
                    Colors.transparent,
              ),
            )
          : null,
      padding: WidgetStatePropertyAll(widget.size.padding(spacing)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: borderRadius),
      ),
      minimumSize: WidgetStatePropertyAll(Size(0, widget.size.minHeight)),
      alignment: Alignment.center,
    );
  }
}

/// Default animation duration for button state transitions.
const _kButtonAnimationDuration = Duration(milliseconds: 200);

/// Internal widget for button content with animated transitions.
class const _P24ButtonContent({
  required final bool isLoading,
  required final String label,
  required final TextStyle textStyle,
  required final double iconSize,
  required final Color loadingColor,
  required final P24SpacingExtension spacing,
  final IconData? leadingIcon,
  final IconData? trailingIcon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = _buildContent();

    return AnimatedSwitcher(
      duration: _kButtonAnimationDuration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          // Invisible content keeps the size while the spinner shows; when
          // the content itself is current it would only duplicate the label.
          if (isLoading) Opacity(opacity: 0, child: content),
          // Previous children (animating out)
          ...previousChildren,
          // Current child (animating in)
          ?currentChild,
        ],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: isLoading
          ? SizedBox(
              key: const ValueKey('loading'),
              height: iconSize,
              width: iconSize,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(loadingColor),
              ),
            )
          : KeyedSubtree(key: const ValueKey('content'), child: content),
    );
  }

  Widget _buildContent() {
    final hasLeading = leadingIcon != null;
    final hasTrailing = trailingIcon != null;

    if (!hasLeading && !hasTrailing) {
      return Text(label, style: textStyle);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (hasLeading) ...[
          Icon(leadingIcon, size: iconSize),
          SizedBox(width: spacing.sm),
        ],
        Text(label, style: textStyle),
        if (hasTrailing) ...[
          SizedBox(width: spacing.sm),
          Icon(trailingIcon, size: iconSize),
        ],
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<bool>('isLoading', isLoading))
      ..add(StringProperty('label', label))
      ..add(DiagnosticsProperty<TextStyle>('textStyle', textStyle))
      ..add(DoubleProperty('iconSize', iconSize))
      ..add(ColorProperty('loadingColor', loadingColor))
      ..add(DiagnosticsProperty<P24SpacingExtension>('spacing', spacing))
      ..add(DiagnosticsProperty<IconData?>('leadingIcon', leadingIcon))
      ..add(DiagnosticsProperty<IconData?>('trailingIcon', trailingIcon));
  }
}
