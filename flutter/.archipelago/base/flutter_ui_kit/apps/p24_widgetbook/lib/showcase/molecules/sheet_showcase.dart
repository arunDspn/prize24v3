import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the sheet showcase component for Widgetbook.
WidgetbookComponent sheetShowcaseComponent() => WidgetbookComponent(
  name: 'Sheet',
  useCases: [
    WidgetbookUseCase(name: 'P24Sheet', builder: _buildP24SheetUseCase),
  ],
);

Widget _buildP24SheetUseCase(BuildContext context) {
  final title = context.knobs.string(
    label: 'Title',
    initialValue: 'Select an Option',
  );

  final hasTitle = context.knobs.boolean(
    label: 'Has Title',
    initialValue: true,
  );

  final itemCount = context.knobs.double
      .slider(label: 'Item Count', initialValue: 3, min: 1, max: 8)
      .round();

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Button(
        label: 'Show Sheet',
        onPressed: () {
          P24Sheet.show<void>(
            context: context,
            title: hasTitle ? title : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                itemCount,
                (index) => ListTile(
                  leading: const Icon(Icons.circle_outlined),
                  title: Text('Option ${index + 1}'),
                  subtitle: Text('Description for option ${index + 1}'),
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
