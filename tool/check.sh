#!/bin/zsh
# Analyze, then run the given tests (default: all), printing only failures.
cd "${0:A:h}/.."
L=$(mktemp)
flutter analyze > $L 2>&1 || { grep -E 'error|warning|info' $L | cut -c1-260 | head -20; exit 1; }
flutter test "$@" 2>&1 | tr '\r' '\n' > $L
grep -E '\[E\]$' $L | sed -E 's#.*/test/#test/#' | sort -u
grep -E '\[E\]$|The following' -A8 $L | grep -vE '^#|package:|dart:|^--$|^ *$|drift|^Here is' | cut -c1-230 | head -70
grep -E 'All tests passed|Some tests failed' $L | tail -1
grep -q 'All tests passed' $L
