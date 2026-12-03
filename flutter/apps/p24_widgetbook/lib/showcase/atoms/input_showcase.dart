import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the input showcase component for Widgetbook.
WidgetbookComponent inputShowcaseComponent() => WidgetbookComponent(
  name: 'Inputs',
  useCases: [
    WidgetbookUseCase(name: 'P24TextField', builder: _buildP24TextFieldUseCase),
    WidgetbookUseCase(name: 'P24Checkbox', builder: _buildP24CheckboxUseCase),
    WidgetbookUseCase(name: 'P24Switch', builder: _buildP24SwitchUseCase),
  ],
);

Widget _buildP24TextFieldUseCase(BuildContext context) {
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

  final label = context.knobs.string(label: 'Label', initialValue: 'Email');

  final hint = context.knobs.string(
    label: 'Hint',
    initialValue: 'Enter your email',
  );

  final helperText = context.knobs.string(label: 'Helper Text');

  final errorText = context.knobs.string(label: 'Error Text');

  final isDisabled = context.knobs.boolean(label: 'Disabled');

  final isRequired = context.knobs.boolean(label: 'Required');

  final hasPrefixIcon = context.knobs.boolean(label: 'Prefix Icon');

  final hasSuffixIcon = context.knobs.boolean(label: 'Suffix Icon');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 320,
        child: P24TextField(
          variant: variant,
          size: size,
          label: label.isEmpty ? null : label,
          hint: hint.isEmpty ? null : hint,
          helperText: helperText.isEmpty ? null : helperText,
          errorText: errorText.isEmpty ? null : errorText,
          enabled: !isDisabled,
          isRequired: isRequired,
          prefixIcon: hasPrefixIcon ? const Icon(Icons.email_outlined) : null,
          suffixIcon: hasSuffixIcon ? const Icon(Icons.check_circle) : null,
        ),
      ),
    ),
  );
}

Widget _buildP24CheckboxUseCase(BuildContext context) {
  final label = context.knobs.string(
    label: 'Label',
    initialValue: 'Accept terms and conditions',
  );

  final isChecked = context.knobs.boolean(label: 'Checked');

  final isDisabled = context.knobs.boolean(label: 'Disabled');

  final isError = context.knobs.boolean(label: 'Error State');

  final tristate = context.knobs.boolean(label: 'Tristate');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Checkbox(
        value: tristate ? (isChecked ? true : null) : isChecked,
        onChanged: (value) {},
        label: label.isEmpty ? null : label,
        isDisabled: isDisabled,
        isError: isError,
        tristate: tristate,
      ),
    ),
  );
}

Widget _buildP24SwitchUseCase(BuildContext context) {
  final label = context.knobs.string(
    label: 'Label',
    initialValue: 'Quiet hours',
  );
  final description = context.knobs.string(
    label: 'Description',
    initialValue: 'Mute notifications overnight',
  );
  final value = context.knobs.boolean(label: 'On');
  final isDisabled = context.knobs.boolean(label: 'Disabled');

  return Center(
    child: P24Switch(
      value: value,
      onChanged: isDisabled ? null : (_) {},
      label: label.isEmpty ? null : label,
      description: description.isEmpty ? null : description,
    ),
  );
}
