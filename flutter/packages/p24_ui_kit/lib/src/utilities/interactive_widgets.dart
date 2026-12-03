import 'package:flutter/widgets.dart';
import 'package:p24_ui_kit/src/components/atoms/buttons/p24_button.dart';
import 'package:p24_ui_kit/src/components/atoms/buttons/p24_icon_button.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_checkbox.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_masked_input.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_password_field.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_pin_input.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_switch.dart';
import 'package:p24_ui_kit/src/components/atoms/inputs/p24_text_field.dart';
import 'package:p24_ui_kit/src/components/molecules/otp/p24_otp_input.dart';

/// Whether [element] is a kit control a UI driver (Marionette, debug builds)
/// should report as tappable or typeable.
///
/// The controls wrap Material widgets the driver already finds; matching the
/// kit type as well lets an agent target them by their design-system name.
/// Add a new interactive kit control here.
bool isUiKitInteractive(Element element) => switch (element.widget) {
  P24Button() ||
  P24IconButton() ||
  P24TextField() ||
  P24PasswordField() ||
  P24MaskedInput() ||
  P24PinInput() ||
  P24OtpInput() ||
  P24Checkbox() ||
  P24Switch() => true,
  _ => false,
};
