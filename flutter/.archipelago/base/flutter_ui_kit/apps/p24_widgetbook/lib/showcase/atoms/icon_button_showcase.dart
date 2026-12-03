import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the icon button showcase component for Widgetbook.
WidgetbookComponent iconButtonShowcaseComponent() => WidgetbookComponent(
  name: 'Icon Buttons',
  useCases: [
    WidgetbookUseCase(
      name: 'P24IconButton',
      builder: _buildP24IconButtonUseCase,
    ),
  ],
);

Widget _buildP24IconButtonUseCase(BuildContext context) {
  final variant = context.knobs.object.dropdown<P24IconButtonVariant>(
    label: 'Variant',
    options: P24IconButtonVariant.values,
    initialOption: P24IconButtonVariant.filled,
    labelBuilder: (variant) => variant.name,
  );

  final size = context.knobs.object.dropdown<P24IconButtonSize>(
    label: 'Size',
    options: P24IconButtonSize.values,
    initialOption: P24IconButtonSize.md,
    labelBuilder: (size) => size.name,
  );

  final isDisabled = context.knobs.boolean(label: 'Disabled');

  final isLoading = context.knobs.boolean(label: 'Loading');

  final isSelected = context.knobs.boolean(label: 'Selected');

  final hasTooltip = context.knobs.boolean(label: 'Show Tooltip');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24IconButton(
        icon: Icons.add,
        variant: variant,
        size: size,
        isLoading: isLoading,
        isSelected: isSelected,
        tooltip: hasTooltip ? 'Add item' : null,
        onPressed: isDisabled ? null : () {},
      ),
    ),
  );
}
