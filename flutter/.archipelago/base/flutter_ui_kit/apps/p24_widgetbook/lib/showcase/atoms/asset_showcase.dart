import 'package:material_ui/material_ui.dart';
import 'package:p24_asset/p24_asset.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the asset widget showcase component for Widgetbook.
WidgetbookComponent assetShowcaseComponent() => WidgetbookComponent(
  name: 'Asset Widget',
  useCases: [
    WidgetbookUseCase(
      name: 'P24AssetWidget — Icon',
      builder: _buildIconAssetUseCase,
    ),
    WidgetbookUseCase(
      name: 'P24AssetWidget — All Icons',
      builder: (context) => const _AllIconsShowcase(),
    ),
  ],
);

Widget _buildIconAssetUseCase(BuildContext context) {
  final size = context.knobs.double.slider(
    label: 'Size',
    initialValue: 32,
    min: 16,
    max: 96,
    divisions: 10,
  );

  final useColor = context.knobs.boolean(label: 'Tint Color');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24AssetWidget.icon(
        P24ActionsIcons.search,
        size: size,
        color: useColor ? context.colors.action.primary.active : null,
      ),
    ),
  );
}

class const _AllIconsShowcase() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final typography = context.typography;
    final colors = context.colors;

    final allIcons = <P24IconAsset>[
      ...P24ActionsIcons.values,
      ...P24ArrowsIcons.values,
      ...P24CommunicationIcons.values,
      ...P24EssentialsIcons.values,
      ...P24FeedbackIcons.values,
      ...P24FilesIcons.values,
      ...P24FinanceIcons.values,
      ...P24MapsIcons.values,
      ...P24MediaIcons.values,
      ...P24SecurityIcons.values,
      ...P24TimeIcons.values,
      ...P24UsersIcons.values,
    ];

    return ListView(
      padding: EdgeInsets.all(spacing.lg),
      children: [
        Text('Design System Icons', style: typography.heading.h5),
        SizedBox(height: spacing.md),
        Text(
          '${allIcons.length} icons across all categories',
          style: typography.body.small.copyWith(color: colors.foreground.muted),
        ),
        SizedBox(height: spacing.lg),
        Wrap(
          spacing: spacing.md,
          runSpacing: spacing.md,
          children: allIcons.map((icon) => _IconTile(icon: icon)).toList(),
        ),
        SizedBox(height: spacing.xl),
      ],
    );
  }
}

class const _IconTile({required final P24IconAsset icon})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final typography = context.typography;
    final colors = context.colors;
    final radius = context.radius;

    return Container(
      width: 72,
      padding: EdgeInsets.all(spacing.sm),
      decoration: BoxDecoration(
        color: colors.background.subtle,
        borderRadius: radius.border.md,
        border: Border.all(color: colors.outline.subtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          P24AssetWidget.icon(icon, color: colors.foreground.main),
          SizedBox(height: spacing.xs),
          Text(
            icon.defaultSemanticLabel,
            style: typography.label.caption.copyWith(
              color: colors.foreground.subtle,
              fontSize: 9,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
