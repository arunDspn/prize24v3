import 'package:material_ui/material_ui.dart';
import 'package:p24_asset/p24_asset.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the icon showcase component for Widgetbook.
WidgetbookComponent iconShowcaseComponent() => WidgetbookComponent(
  name: 'Icons',
  useCases: [
    WidgetbookUseCase(
      name: 'P24Icon — Flutter IconData',
      builder: _buildFlutterIconUseCase,
    ),
    WidgetbookUseCase(
      name: 'P24Icon — Design System Asset',
      builder: _buildAssetIconUseCase,
    ),
  ],
);

Widget _buildFlutterIconUseCase(BuildContext context) {
  final size = context.knobs.double.slider(
    label: 'Size',
    initialValue: 24,
    min: 12,
    max: 64,
    divisions: 13,
  );

  final useColor = context.knobs.boolean(label: 'Custom Color');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Icon.data(
        Icons.star,
        size: size,
        color: useColor ? context.colors.action.primary.active : null,
      ),
    ),
  );
}

Widget _buildAssetIconUseCase(BuildContext context) {
  final size = context.knobs.double.slider(
    label: 'Size',
    initialValue: 24,
    min: 12,
    max: 64,
    divisions: 13,
  );

  final useColor = context.knobs.boolean(label: 'Custom Color');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Icon.asset(
        P24ActionsIcons.search,
        size: size,
        color: useColor ? context.colors.action.primary.active : null,
      ),
    ),
  );
}
