import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the sliding text showcase component for Widgetbook.
WidgetbookComponent slidingTextShowcaseComponent() => WidgetbookComponent(
  name: 'Sliding Text',
  useCases: [
    WidgetbookUseCase(
      name: 'P24SlidingText',
      builder: _buildP24SlidingTextUseCase,
    ),
  ],
);

Widget _buildP24SlidingTextUseCase(BuildContext context) {
  final direction = context.knobs.object.dropdown<P24SlideDirection>(
    label: 'Direction',
    options: P24SlideDirection.values,
    initialOption: P24SlideDirection.up,
    labelBuilder: (d) => d.name,
  );

  final durationMs = context.knobs.double.slider(
    label: 'Duration (ms)',
    initialValue: 300,
    min: 100,
    max: 1000,
    divisions: 18,
  );

  final value = context.knobs.string(label: 'Value', initialValue: '1,234.56');

  final typography = context.typography;

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Current Balance',
            style: typography.label.captionMedium.copyWith(
              color: context.colors.foreground.muted,
            ),
          ),
          const SizedBox(height: 8),
          P24SlidingText(
            value: value.isEmpty ? '0' : value,
            direction: direction,
            duration: Duration(milliseconds: durationMs.toInt()),
            style: typography.display.large.copyWith(
              color: context.colors.foreground.main,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Change the "Value" knob to see characters animate',
            style: typography.body.small.copyWith(
              color: context.colors.foreground.muted,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _CounterDemo(direction: direction),
        ],
      ),
    ),
  );
}

class const _CounterDemo({required final P24SlideDirection direction})
    extends StatefulWidget {
  @override
  State<_CounterDemo> createState() => _CounterDemoState();
}

class _CounterDemoState() extends State<_CounterDemo> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Interactive Counter',
          style: typography.label.captionMedium.copyWith(
            color: colors.foreground.subtle,
          ),
        ),
        SizedBox(height: spacing.sm),
        P24SlidingText(
          value: _count.toString(),
          direction: widget.direction,
          style: typography.heading.h1.copyWith(color: colors.foreground.main),
        ),
        SizedBox(height: spacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            P24IconButton(
              icon: Icons.remove,
              variant: P24IconButtonVariant.filledTonal,
              onPressed: () => setState(() => _count--),
            ),
            SizedBox(width: spacing.md),
            P24IconButton(
              icon: Icons.add,
              variant: P24IconButtonVariant.filled,
              onPressed: () => setState(() => _count++),
            ),
          ],
        ),
      ],
    );
  }
}
