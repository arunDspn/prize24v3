#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
if ! grep -q '^BLOC = True' "$root/scripts/agent-harness/rules.py"; then echo "ok   state rule is off without bloc or cubit"; exit 0; fi
s=features/x/lib/src/presentation/bloc/x_state.dart
t "plain state class" 2 "$(w Write $s 'class XLoaded {')"
t "final class" 2 "$(w Write $s 'final class XLoaded {')"
t "marker" 0 "$(w Write $s 'class XLoaded {} // state-ok: never compared')"
t "freezed sealed state passes" 0 "$(w Write $s 'sealed class XState with _$XState {')"
t "Equatable state passes" 0 "$(w Write $s 'class XLoaded extends Equatable {')"
t "outside a bloc dir" 0 "$(w Write features/x/lib/src/x_state.dart 'class XLoaded {')"
exit $fail
