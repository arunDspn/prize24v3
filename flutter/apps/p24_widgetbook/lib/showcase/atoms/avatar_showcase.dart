import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the avatar showcase component for Widgetbook.
WidgetbookComponent avatarShowcaseComponent() => WidgetbookComponent(
  name: 'Avatars',
  useCases: [
    WidgetbookUseCase(name: 'P24Avatar', builder: _buildP24AvatarUseCase),
  ],
);

Widget _buildP24AvatarUseCase(BuildContext context) {
  final size = context.knobs.object.dropdown<P24AvatarSize>(
    label: 'Size',
    options: P24AvatarSize.values,
    initialOption: P24AvatarSize.md,
    labelBuilder: (size) => size.name,
  );

  final contentType = context.knobs.object.dropdown<_AvatarContentType>(
    label: 'Content Type',
    options: _AvatarContentType.values,
    initialOption: _AvatarContentType.initials,
    labelBuilder: (type) => type.name,
  );

  final initials = context.knobs.string(label: 'Initials', initialValue: 'JD');

  final hasBorder = context.knobs.boolean(label: 'Show Border');

  final isTappable = context.knobs.boolean(label: 'Tappable');

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: P24Avatar(
        size: size,
        imageUrl: contentType == _AvatarContentType.image
            ? 'https://i.pravatar.cc/150?img=3'
            : null,
        initials: contentType == _AvatarContentType.initials ? initials : null,
        icon: contentType == _AvatarContentType.icon ? Icons.person : null,
        borderWidth: hasBorder ? 2 : null,
        onTap: isTappable ? () {} : null,
      ),
    ),
  );
}

/// Avatar content type for the use case.
enum _AvatarContentType() {
  /// Show image from URL.
  image,

  /// Show initials.
  initials,

  /// Show icon.
  icon,
}
