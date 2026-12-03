import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the button showcase component for Widgetbook.
WidgetbookComponent buttonShowcaseComponent() => WidgetbookComponent(
  name: 'Buttons',
  useCases: [
    WidgetbookUseCase(name: 'P24Button', builder: _buildP24ButtonUseCase),
  ],
);

Widget _buildP24ButtonUseCase(BuildContext context) {
  final style = context.knobs.object.dropdown<P24ButtonStyle>(
    label: 'Style',
    options: P24ButtonStyle.values,
    initialOption: P24ButtonStyle.filled,
    labelBuilder: (style) => style.name,
  );

  final color = context.knobs.object.dropdown<P24ButtonColor>(
    label: 'Color',
    options: P24ButtonColor.values,
    initialOption: P24ButtonColor.primary,
    labelBuilder: (color) => color.name,
  );

  final size = context.knobs.object.dropdown<P24ButtonSize>(
    label: 'Size',
    options: P24ButtonSize.values,
    initialOption: P24ButtonSize.md,
    labelBuilder: (size) => size.name,
  );

  final label = context.knobs.string(label: 'Label', initialValue: 'Button');

  final isDisabled = context.knobs.boolean(label: 'Disabled');

  final isLoading = context.knobs.boolean(label: 'Loading');

  final isExpanded = context.knobs.boolean(label: 'Expanded');

  final hasLeadingIcon = context.knobs.boolean(label: 'Leading Icon');

  final hasTrailingIcon = context.knobs.boolean(label: 'Trailing Icon');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Button(
        label: label,
        style: style,
        color: color,
        size: size,
        onPressed: isDisabled ? null : () {},
        isLoading: isLoading,
        isExpanded: isExpanded,
        leadingIcon: hasLeadingIcon ? Icons.add : null,
        trailingIcon: hasTrailingIcon ? Icons.arrow_forward : null,
      ),
    ),
  );
}
