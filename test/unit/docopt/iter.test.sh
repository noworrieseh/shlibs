# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map
# import: data.array
. "$TEST_ROOT/test/unit/docopt/_usage.sh"

USAGE='Usage:
  prog [-k] [--name=NAME]

Options:
  -k              A flag
  --name=NAME     A name
'

test_cursor_over_the_names() {
    docopt.parse --var A "$USAGE" -k
    docopt.iter --var A it
    assert_eq 0 "$?"
    data.array.next it i k; assert_eq 0 "$?"
    assert_eq 0 "$i"; assert_eq -k "$k"
    data.array.next it i k; assert_eq --name "$k"
    data.array.next it i k; assert_eq 1 "$?"
}

test_default_docopt_var() {
    docopt.parse "$USAGE" -k
    docopt.iter it
    assert_eq 0 "$?"
    data.array.next it i k; assert_eq -k "$k"
}

test_setting_docopt_var() {
    docopt.parse --var ARGS "$USAGE" --name z
    local SHLIBS_CFG_docopt_var=ARGS
    docopt.iter it
    assert_eq 0 "$?"
    data.array.next it i k; assert_eq -k "$k"
}

test_starts_over() {
    docopt.parse --var A "$USAGE" -k
    docopt.iter --var A it
    data.array.next it i k; data.array.next it i k
    docopt.iter --var A it
    data.array.next it i k; assert_eq -k "$k"
}

test_iterfree() {
    docopt.parse --var A "$USAGE" -k
    docopt.iter --var A it
    data.array.iterfree it
    data.array.next it i k; assert_eq 2 "$?"
}

test_wrong_arguments() {
    docopt.parse --var A "$USAGE" -k
    run "docopt.iter"; assert_eq 2 "$RC"
    run "docopt.iter --var A"; assert_eq 2 "$RC"
    run "docopt.iter --var A it extra"; assert_eq 2 "$RC"
    run "docopt.iter --var A 'bad name'"; assert_eq 2 "$RC"
    run "docopt.iter --var A A"; assert_eq 2 "$RC"
    run "docopt.iter --var A A_TYPE"; assert_eq 2 "$RC"
    run "docopt.iter --var A A_NAMES"; assert_eq 2 "$RC"
    docopt.iter --var A it
    assert_eq 0 "$?"
    # the results are untouched
    data.map.istrue A -k; assert_eq 0 "$?"
    run "docopt.iter --var NOTAMAP it"; assert_eq 2 "$RC"
}

test_perf() {
    docopt.parse --var A "$USAGE" -k
    case $TEST_SHELL in bash3|dash) _budget=500 ;; *) _budget=250 ;; esac
    assert_perf "$_budget" 200 'docopt.iter --var A it'
}
