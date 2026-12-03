import 'package:p24/app.dart';
import 'package:p24/bootstrap.dart';

// archipelago:imports:start
// archipelago:imports:end

void main() => bootstrap(
  flavor: 'production',
  builder: (result) => P24App(router: result.requireRouter),
);
