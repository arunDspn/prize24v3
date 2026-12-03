#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "private method returning Widget" 2 "$(w Write features/x/lib/a.dart '  Widget _buildHeader(BuildContext context) {')"
t "static private builder" 2 "$(w Write apps/a/lib/a.dart '  static Widget _row() => const SizedBox();')"
t "marker" 0 "$(w Write features/x/lib/a.dart '  Widget _item(BuildContext c, int i) => Tile(i); // widget-ok: ListView itemBuilder')"
t "public build passes" 0 "$(w Write features/x/lib/a.dart '  Widget build(BuildContext context) {')"
t "class-based widget passes" 0 "$(w Write features/x/lib/a.dart 'class _Header extends StatelessWidget {')"
t "tests exempt" 0 "$(w Write features/x/test/a_test.dart 'Widget _wrap(Widget w) => MaterialApp(home: w);')"
exit $fail
