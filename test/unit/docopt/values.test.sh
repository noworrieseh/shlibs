# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map
# import: data.array
. "$TEST_ROOT/test/unit/docopt/_usage.sh"

USAGE='Usage:
  prog [-H HEADER]... [--name=NAME] <file>...

Options:
  -H HEADER      Add a header (repeatable)
  --name=NAME    A name
'

parse() { docopt.parse --var A "$USAGE" "$@"; }

test_list_values() {
    parse -H 'Accept: application/json' -H 'X-Token: abc' f.txt
    data.array.local got
    docopt.values --var A -H got
    assert_eq 0 "$?"
    data.array.length got n; assert_eq 2 "$n"
    data.array.get got 0 v; assert_eq 'Accept: application/json' "$v"
    data.array.get got 1 v; assert_eq 'X-Token: abc' "$v"
}

test_scalar_value() {
    parse --name=hello f.txt
    data.array.local got
    docopt.values --var A --name got
    assert_eq 0 "$?"
    data.array.length got n; assert_eq 1 "$n"
    data.array.get got 0 v; assert_eq hello "$v"
}

test_missing_key() {
    parse f.txt
    data.array.local got
    data.array.fill got stale
    docopt.values --var A --bogus got
    assert_eq 1 "$?"
    data.array.length got n; assert_eq 0 "$n"
}

test_empty_list() {
    parse f.txt
    data.array.local got
    docopt.values --var A -H got
    assert_eq 0 "$?"
    data.array.length got n; assert_eq 0 "$n"
}

test_positionals() {
    parse -H h a.txt b.txt
    data.array.local got
    docopt.values --var A '<file>' got
    assert_eq 0 "$?"
    data.array.length got n; assert_eq 2 "$n"
    data.array.get got 0 v; assert_eq a.txt "$v"
    data.array.get got 1 v; assert_eq b.txt "$v"
}

test_default_docopt_var() {
    docopt.parse "$USAGE" -H one f.txt
    data.array.local got
    docopt.values -H got
    assert_eq 0 "$?"
    data.array.get got 0 v; assert_eq one "$v"
}

test_wrong_arguments() {
    parse f.txt
    data.array.local got
    run "docopt.values --var A -H"; assert_eq 2 "$RC"
    run "docopt.values --var A -H got extra"; assert_eq 2 "$RC"
    run "docopt.values --var NOTAMAP -H got"; assert_eq 2 "$RC"
    run "docopt.values --var A -H 'bad name'"; assert_eq 2 "$RC"
}

test_perf() {
    parse -H 'Accept: application/json' -H 'X-Token: abc' f.txt
    data.array.local got
    case $TEST_SHELL in bash3|dash) _budget=1000 ;; *) _budget=500 ;; esac
    assert_perf "$_budget" 200 'docopt.values --var A -H got'
}
