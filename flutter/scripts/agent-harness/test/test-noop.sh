#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "Noop-named public class in a noop package" 2 "$(w Write features/d/d_noop/lib/src/sdk.dart 'class DebuggerNoopSDKImpl implements DebuggerSDK {')"
t "mirrored impl name passes" 0 "$(w Write features/d/d_noop/lib/src/sdk.dart 'class DebuggerSDKImpl implements DebuggerSDK {')"
t "private helper passes" 0 "$(w Write features/d/d_noop/lib/src/sdk.dart 'class _NoopSink {}')"
t "marker" 0 "$(w Write features/d/d_noop/lib/src/sdk.dart 'class NoopClock {} // noop-ok: has no impl twin')"
t "Noop name outside a noop package" 0 "$(w Write shared/x/lib/a.dart 'class NoopLogger {}')"
exit $fail
