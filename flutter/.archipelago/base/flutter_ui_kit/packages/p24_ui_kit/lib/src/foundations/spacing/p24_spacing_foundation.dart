import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/spacing/p24_spacing_token.dart';

/// Spacing foundation providing pre-configured EdgeInsets.
abstract final class P24SpacingFoundation() {
  static const EdgeInsets allNone = EdgeInsets.zero;
  static const EdgeInsets allXxs = EdgeInsets.all(P24SpacingToken.xxs);
  static const EdgeInsets allXs = EdgeInsets.all(P24SpacingToken.xs);
  static const EdgeInsets allSm = EdgeInsets.all(P24SpacingToken.sm);
  static const EdgeInsets allMd = EdgeInsets.all(P24SpacingToken.md);
  static const EdgeInsets allLg = EdgeInsets.all(P24SpacingToken.lg);
  static const EdgeInsets allXl = EdgeInsets.all(P24SpacingToken.xl);
  static const EdgeInsets allXl2 = EdgeInsets.all(P24SpacingToken.xl2);
  static const EdgeInsets allXl3 = EdgeInsets.all(P24SpacingToken.xl3);
  static const EdgeInsets allXl4 = EdgeInsets.all(P24SpacingToken.xl4);

  static const EdgeInsets horizontalXxs = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xxs,
  );
  static const EdgeInsets horizontalXs = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xs,
  );
  static const EdgeInsets horizontalSm = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.sm,
  );
  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.md,
  );
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.lg,
  );
  static const EdgeInsets horizontalXl = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xl,
  );
  static const EdgeInsets horizontalXl2 = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xl2,
  );
  static const EdgeInsets horizontalXl3 = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xl3,
  );
  static const EdgeInsets horizontalXl4 = EdgeInsets.symmetric(
    horizontal: P24SpacingToken.xl4,
  );

  static const EdgeInsets verticalXxs = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xxs,
  );
  static const EdgeInsets verticalXs = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xs,
  );
  static const EdgeInsets verticalSm = EdgeInsets.symmetric(
    vertical: P24SpacingToken.sm,
  );
  static const EdgeInsets verticalMd = EdgeInsets.symmetric(
    vertical: P24SpacingToken.md,
  );
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(
    vertical: P24SpacingToken.lg,
  );
  static const EdgeInsets verticalXl = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xl,
  );
  static const EdgeInsets verticalXl2 = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xl2,
  );
  static const EdgeInsets verticalXl3 = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xl3,
  );
  static const EdgeInsets verticalXl4 = EdgeInsets.symmetric(
    vertical: P24SpacingToken.xl4,
  );
}
