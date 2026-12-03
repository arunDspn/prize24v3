import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_token.dart';

/// Semantic color foundation for the design system.
///
/// Provides color constants organized by purpose for light and dark themes.
abstract final class P24ColorFoundation() {
  // ============================================================
  // Background Colors
  // ============================================================

  // Light theme backgrounds (primary-tinted)
  static const Color bgMain = P24ColorToken.primary50;
  static const Color bgSubtle = P24ColorToken.primary100;
  static const Color bgStrong = P24ColorToken.primary200;
  static const Color bgInverse = P24ColorToken.slate900;

  // Dark theme backgrounds (deep slate, not pure black)
  static const Color bgMainDark = P24ColorToken.slate900;
  static const Color bgSubtleDark = P24ColorToken.slate800;
  static const Color bgStrongDark = P24ColorToken.slate950;
  static const Color bgInverseDark = P24ColorToken.slate50;

  // Card backgrounds
  static const Color bgCard = P24ColorToken.white;
  static const Color bgCardSecondary = P24ColorToken.primary50;
  static const Color bgCardDark = P24ColorToken.slate800;
  static const Color bgCardSecondaryDark = P24ColorToken.slate700;

  // ============================================================
  // Foreground Colors
  // ============================================================

  // Light theme foreground (slate)
  static const Color foregroundMain = P24ColorToken.slate800;
  // Muted is slate600, not 400/500: slate500 is 4.76:1 on white but only
  // 4.25:1 on bgMain (primary50), the scaffold surface. Subtle moves up to
  // slate700 so main > subtle > muted stay distinct.
  static const Color foregroundSubtle = P24ColorToken.slate700;
  static const Color foregroundMuted = P24ColorToken.slate600;
  static const Color foregroundDisabled = P24ColorToken.slate300;
  static const Color foregroundInverse = P24ColorToken.white;

  // Dark theme foreground
  static const Color foregroundMainDark = P24ColorToken.slate50;
  static const Color foregroundSubtleDark = P24ColorToken.slate200;
  // slate500 is 3.75:1 on bgMainDark and slate400 is 4.04:1 on
  // bgCardSecondaryDark; slate300 clears 4.5:1 on every dark surface.
  static const Color foregroundMutedDark = P24ColorToken.slate300;
  static const Color foregroundDisabledDark = P24ColorToken.slate600;
  static const Color foregroundInverseDark = P24ColorToken.slate900;

  // Semantic foreground colors
  //
  // Deliberately the 800 shade, not 600: the 600 shade fails WCAG AA
  // (4.5:1) as text against bgMain, its own *Bg 50-tint, and (for
  // success/warning/info) even plain white — verified by direct
  // contrast-ratio computation, not assumption. 800 clears every one of
  // those backgrounds with margin (6.3-8.3:1). Root-caused from a Kirana
  // color-audit finding.
  static const Color foregroundSuccess = P24ColorToken.success800;
  static const Color foregroundWarning = P24ColorToken.warning800;
  static const Color foregroundError = P24ColorToken.error800;
  static const Color foregroundInfo = P24ColorToken.info800;
  static const Color foregroundPrimary = P24ColorToken.primary600;

  // primary600 is 2.2:1 on slate900; primary300 clears 4.5:1 on every dark
  // surface.
  static const Color foregroundPrimaryDark = P24ColorToken.primary300;

  // Dark-theme semantic foreground colors. 800 (the light-theme shade
  // above) fails AA against dark backgrounds — a dark-on-dark color has
  // low contrast for the same reason a light-on-light one does. 300 clears
  // bgMainDark/bgCardDark/successBgDark-and-siblings for all four colors
  // (verified by computation; 400 was close but error400 still failed
  // against errorBgDark specifically, so 300 is used for all four to keep
  // one shade instead of a per-color exception).
  static const Color foregroundSuccessDark = P24ColorToken.success300;
  static const Color foregroundWarningDark = P24ColorToken.warning300;
  static const Color foregroundErrorDark = P24ColorToken.error300;
  static const Color foregroundInfoDark = P24ColorToken.info300;

  // ============================================================
  // Action Colors
  // ============================================================

  // Primary action
  static const Color actionPrimary = P24ColorToken.primary600;
  static const Color actionPrimaryHover = P24ColorToken.primary700;
  static const Color actionPrimaryDisabled = P24ColorToken.primary300;

  // Secondary action (cyan)
  static const Color actionSecondary = P24ColorToken.secondary600;
  static const Color actionSecondaryHover = P24ColorToken.secondary700;
  static const Color actionSecondaryDisabled = P24ColorToken.secondary300;

  // Destructive action
  static const Color actionDestructive = P24ColorToken.error600;
  static const Color actionDestructiveHover = P24ColorToken.error700;
  static const Color actionDestructiveDisabled = P24ColorToken.error300;

  // Success action
  static const Color actionSuccess = P24ColorToken.success600;
  static const Color actionSuccessHover = P24ColorToken.success700;
  static const Color actionSuccessDisabled = P24ColorToken.success300;

  // ============================================================
  // Outline/Border Colors
  // ============================================================
  //
  // WCAG 2.1 SC 1.4.11 (Non-text Contrast) requires >=3:1 for borders that
  // are the only way to identify an *active* UI component's boundary or
  // state — verified by direct computation the same way the foreground
  // colors above were (see that section's doc comment; Archipelago-nink).
  // [outlineMain] backs the text field's normal-state border, the card's
  // outlined variant, the checkbox's enabled border and the icon button's
  // enabled border — all non-exempt, active-state component boundaries.
  // The original slate400/slate700 shades read fine to the eye but
  // measured 2.29:1 (light, vs bgMain) and 1.41-1.72:1 (dark, vs
  // bgCardDark/bgMainDark) — well under the 3:1 floor.
  //
  // [outlineSubtle]/[outlineSubtleDark] are deliberately NOT touched here:
  // every current usage (the text field/checkbox/icon button's *disabled*
  // -state border, the avatar's placeholder fill) is an inactive/disabled
  // component, which SC 1.4.11 explicitly exempts ("Inactive Components").
  // Darkening `outlineSubtle` to pass 3:1 would work against its actual
  // job of visually de-emphasizing disabled controls.
  //
  // [outlineFocus]/[outlineFocusDark] already clear 3:1 (3.99/5.98 against
  // bgMain/bgMainDark) and are unchanged.

  // Light theme borders
  static const Color outlineMain = P24ColorToken.slate500;
  static const Color outlineStrong = P24ColorToken.slate500;
  static const Color outlineSubtle = P24ColorToken.slate200;
  static const Color outlineFocus = P24ColorToken.primary500;

  // Dark theme borders
  //
  // outlineMainDark/outlineStrongDark could not simply mirror light theme's
  // slate500 collapse: slate500 clears bgMainDark at only 3.75:1 and
  // bgCardDark at 3.07:1, a razor-thin margin over the 3:1 floor that
  // anti-aliasing/rounding could erode. Moved further up the (inverted,
  // for dark) scale for headroom: outlineMainDark to slate400 (6.96:1 /
  // 5.71:1) and outlineStrongDark to slate300 (12.02:1 / 9.85:1), which
  // also preserves a visible main < strong hierarchy in dark theme even
  // though light theme's palette has no shade between 400 and 500 to do
  // the same.
  static const Color outlineMainDark = P24ColorToken.slate400;
  static const Color outlineStrongDark = P24ColorToken.slate300;
  static const Color outlineSubtleDark = P24ColorToken.slate800;
  static const Color outlineFocusDark = P24ColorToken.primary400;

  // ============================================================
  // Overlay Colors
  // ============================================================

  static const Color overlay = Color(0x80000000);
  static const Color overlayLight = Color(0x4D000000);
  static const Color overlayDark = Color(0xB3000000);

  // ============================================================
  // Semantic Status Colors
  // ============================================================

  static const Color successBg = P24ColorToken.success50;
  static const Color successBgDark = P24ColorToken.success900;
  static const Color successFg = P24ColorToken.success800;

  static const Color warningBg = P24ColorToken.warning50;
  static const Color warningBgDark = P24ColorToken.warning900;
  static const Color warningFg = P24ColorToken.warning800;

  static const Color errorBg = P24ColorToken.error50;
  static const Color errorBgDark = P24ColorToken.error900;
  static const Color errorFg = P24ColorToken.error800;

  static const Color infoBg = P24ColorToken.info50;
  static const Color infoBgDark = P24ColorToken.info900;
  static const Color infoFg = P24ColorToken.info800;
}
