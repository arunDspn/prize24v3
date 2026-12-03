import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/extensions/extensions.dart';

/// An on/off switch following the design system.
///
/// Without [label] it is the bare switch. With [label] (and optionally
/// [description]) it is a full-width row whose whole surface toggles the
/// switch, for settings screens.
///
/// ```dart
/// P24Switch(
///   value: enabled,
///   onChanged: (value) => setState(() => enabled = value),
///   label: 'Quiet hours',
///   description: 'Mute notifications overnight',
/// )
/// ```
class const P24Switch({
  /// Whether the switch is on.
  required final bool value,

  /// Callback when the user toggles the switch. Null disables it.
  required final ValueChanged<bool>? onChanged,

  /// Optional title shown before the switch.
  final String? label,

  /// Optional supporting text under [label].
  final String? description,
  super.key,
}) extends StatelessWidget {
  /// Creates an [P24Switch].
  this;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final typography = context.typography;
    final enabled = onChanged != null;

    final toggle = Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStatePropertyAll(
        enabled ? colors.foreground.inverse : colors.foreground.disabled,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.action.primary.active.withValues(alpha: enabled ? 1 : 0.4)
            : colors.outline.subtle,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );

    if (label == null) {
      return toggle;
    }

    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label!,
                      style: typography.body.regular.copyWith(
                        color: enabled
                            ? colors.foreground.main
                            : colors.foreground.disabled,
                      ),
                    ),
                    if (description != null)
                      Text(
                        description!,
                        style: typography.body.small.copyWith(
                          color: colors.foreground.subtle,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: spacing.md),
              // The row is the one focus stop, as in SwitchListTile.
              ExcludeFocus(child: toggle),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<bool>('value', value))
      ..add(StringProperty('label', label))
      ..add(StringProperty('description', description))
      ..add(
        ObjectFlagProperty<ValueChanged<bool>?>.has('onChanged', onChanged),
      );
  }
}
