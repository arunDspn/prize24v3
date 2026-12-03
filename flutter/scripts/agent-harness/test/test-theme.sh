#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "Theme.of in feature lib" 2 "$(w Write features/x/lib/a.dart 'final c = Theme.of(context).colorScheme;')"
t "marker line above" 0 "$(w Write features/x/lib/a.dart $'// theme-ok: Material default needed\nfinal c = Theme.of(context);')"
t "context.colors passes" 0 "$(w Write features/x/lib/a.dart 'final c = context.colors.primary;')"
t "debugger feature exempt" 0 "$(w Write features/app_debugger/lib/a.dart 'final c = Theme.of(context);')"
t "ui kit exempt" 0 "$(w Write packages/app_ui_kit/lib/a.dart 'final c = Theme.of(context);')"
t "feature tests exempt" 0 "$(w Write features/x/test/a_test.dart 'final c = Theme.of(context);')"
put features/x/lib/b.dart $'final a = Theme.of(context);\nfinal b = 1;\n'
t "Edit leaving an old violation untouched" 0 "$(w Edit features/x/lib/b.dart 'final b = 2;' 'final b = 1;')"
t "Edit adding a violation" 2 "$(w Edit features/x/lib/b.dart $'final b = 1;\nfinal d = Theme.of(context);' 'final b = 1;')"
exit $fail
