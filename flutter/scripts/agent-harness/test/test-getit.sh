#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "asNewInstance in feature lib" 2 "$(w Write features/x/lib/di.dart 'final c = GetIt.asNewInstance();')"
t "marker" 0 "$(w Write features/x/lib/di.dart 'final c = GetIt.asNewInstance(); // getit-ok: isolate entry point')"
t "shared feature_sdk exempt" 0 "$(w Write shared/feature_sdk/lib/src/feature_container.dart 'final child = GetIt.asNewInstance();')"
t "feature tests exempt" 0 "$(w Write features/x/test/di_test.dart 'final c = GetIt.asNewInstance();')"
exit $fail
