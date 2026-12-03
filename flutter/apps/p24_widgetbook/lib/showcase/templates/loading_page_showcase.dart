import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:widgetbook/widgetbook.dart';

/// Creates the loading page template showcase component for Widgetbook.
WidgetbookComponent loadingPageShowcaseComponent() => WidgetbookComponent(
  name: 'LoadingPageTemplate',
  useCases: [
    WidgetbookUseCase(
      name: 'P24LoadingPageTemplate',
      builder: _buildP24LoadingPageTemplateUseCase,
    ),
  ],
);

Widget _buildP24LoadingPageTemplateUseCase(BuildContext context) {
  final message = context.knobs.string(
    label: 'Message',
    initialValue: 'Loading your data...',
  );

  final hasCustomIndicator = context.knobs.boolean(label: 'Custom Indicator');

  return P24LoadingPageTemplate(
    message: message.isEmpty ? null : message,
    indicator: hasCustomIndicator ? const _CustomLoadingIndicator() : null,
  );
}

class const _CustomLoadingIndicator() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 48,
      height: 48,
      child: CircularProgressIndicator(
        strokeWidth: 3,
        backgroundColor: colors.action.primary.active.withValues(alpha: 0.2),
        valueColor: AlwaysStoppedAnimation<Color>(colors.action.primary.active),
      ),
    );
  }
}
