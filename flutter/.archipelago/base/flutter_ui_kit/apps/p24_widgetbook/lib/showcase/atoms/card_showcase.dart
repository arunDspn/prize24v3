import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the card showcase component for Widgetbook.
WidgetbookComponent cardShowcaseComponent() => WidgetbookComponent(
  name: 'Cards',
  useCases: [WidgetbookUseCase(name: 'P24Card', builder: _buildP24CardUseCase)],
);

Widget _buildP24CardUseCase(BuildContext context) {
  final variant = context.knobs.object.dropdown<P24CardVariant>(
    label: 'Variant',
    options: P24CardVariant.values,
    initialOption: P24CardVariant.elevated,
    labelBuilder: (variant) => variant.name,
  );

  final size = context.knobs.object.dropdown<P24CardSize>(
    label: 'Size',
    options: P24CardSize.values,
    initialOption: P24CardSize.md,
    labelBuilder: (size) => size.name,
  );

  final isTappable = context.knobs.boolean(label: 'Tappable');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Card(
        variant: variant,
        size: size,
        width: 280,
        height: 160,
        onTap: isTappable ? () {} : null,
        child: const _CardContent(),
      ),
    ),
  );
}

class const _CardContent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Card Title',
          style: typography.heading.h5.copyWith(color: colors.foreground.main),
        ),
        const SizedBox(height: 8),
        Text(
          'This is a sample card content demonstrating the P24Card component.',
          style: typography.body.small.copyWith(
            color: colors.foreground.subtle,
          ),
        ),
      ],
    );
  }
}
