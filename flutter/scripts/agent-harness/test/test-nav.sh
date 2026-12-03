#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "Navigator.push in a feature" 2 "$(w Write features/x/lib/a.dart 'Navigator.push(context, route);')"
t "Navigator.of(context).pushNamed in the app" 2 "$(w Write apps/a/lib/a.dart 'Navigator.of(context).pushNamed("/x");')"
t "hand-built MaterialPageRoute" 2 "$(w Write features/x/y_impl/lib/a.dart 'final r = MaterialPageRoute(builder: (_) => P());')"
t "marker" 0 "$(w Write features/x/lib/a.dart 'Navigator.push(context, r); // nav-ok: native dialog route')"
t "Navigator.pop passes" 0 "$(w Write features/x/lib/a.dart 'Navigator.of(context).pop();')"
t "router push passes" 0 "$(w Write features/x/lib/a.dart 'context.router.push(const XRoute());')"
t "comment passes" 0 "$(w Write features/x/lib/a.dart '// not Navigator.push(context, r)')"
t "tests exempt" 0 "$(w Write features/x/test/a_test.dart 'Navigator.push(context, r);')"
t "shared packages exempt" 0 "$(w Write shared/x/lib/a.dart 'Navigator.push(context, r);')"
exit $fail
