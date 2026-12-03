import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the password field showcase component for Widgetbook.
WidgetbookComponent passwordFieldShowcaseComponent() => WidgetbookComponent(
  name: 'Password Field',
  useCases: [
    WidgetbookUseCase(
      name: 'P24PasswordField',
      builder: _buildP24PasswordFieldUseCase,
    ),
  ],
);

Widget _buildP24PasswordFieldUseCase(BuildContext context) {
  final variant = context.knobs.object.dropdown<P24TextFieldVariant>(
    label: 'Variant',
    options: P24TextFieldVariant.values,
    initialOption: P24TextFieldVariant.bordered,
    labelBuilder: (variant) => variant.name,
  );

  final size = context.knobs.object.dropdown<P24TextFieldSize>(
    label: 'Size',
    options: P24TextFieldSize.values,
    initialOption: P24TextFieldSize.md,
    labelBuilder: (size) => size.name,
  );

  final label = context.knobs.string(label: 'Label', initialValue: 'Password');

  final hint = context.knobs.string(
    label: 'Hint',
    initialValue: 'Enter your password',
  );

  final helperText = context.knobs.string(label: 'Helper Text');

  final errorText = context.knobs.string(label: 'Error Text');

  final isDisabled = context.knobs.boolean(label: 'Disabled');

  final isRequired = context.knobs.boolean(label: 'Required');

  final showStrengthIndicator = context.knobs.boolean(
    label: 'Show Strength Indicator',
  );

  final initiallyObscured = context.knobs.boolean(
    label: 'Initially Obscured',
    initialValue: true,
  );

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 320,
        child: P24PasswordField(
          variant: variant,
          size: size,
          label: label.isEmpty ? null : label,
          hint: hint.isEmpty ? null : hint,
          helperText: helperText.isEmpty ? null : helperText,
          errorText: errorText.isEmpty ? null : errorText,
          enabled: !isDisabled,
          isRequired: isRequired,
          showStrengthIndicator: showStrengthIndicator,
          initiallyObscured: initiallyObscured,
        ),
      ),
    ),
  );
}
