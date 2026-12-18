# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map

U='Usage:
  prog ship new <name>...
  prog add <url> [--speed=<kn>] [--tag=<t>]... [-v...] [--force]

Options:
  --speed=<kn>  speed [default: 10]
  --tag=<t>     a tag
  --force       overwrite
  -v            more'

test_command_and_flag() {
    docopt.parse "$U" add http://x
    docopt.value add V;     assert_eq true "$V"
    docopt.value ship V;    assert_eq false "$V"
    docopt.value --force V; assert_eq false "$V"
}

test_argument_and_option_value() {
    docopt.parse "$U" add 'http://a b' --speed=7
    docopt.value '<url>' V;  assert_eq 'http://a b' "$V"
    docopt.value --speed V;  assert_eq 7 "$V"
}

test_default_value() {
    docopt.parse "$U" add http://x
    docopt.value --speed V;  assert_eq 10 "$V"
}

test_count() {
    docopt.parse "$U" add http://x -v -v -v
    docopt.value -v V;  assert_eq 3 "$V"
}

test_argument_not_given_is_empty() {
    docopt.parse "$U" ship new A
    V=x
    assert_ok "docopt.value '<url>' V"
    docopt.value '<url>' V;  assert_eq '' "$V"
}

test_list_one_per_line() {
    docopt.parse "$U" ship new Guardian 'Royal Oak'
    docopt.value '<name>' V;    assert_eq "$(printf 'Guardian\nRoyal Oak')" "$V"
    docopt.value '<name>,#' V;  assert_eq 2 "$V"
    docopt.value '<name>,1' V;  assert_eq 'Royal Oak' "$V"
}

test_empty_list() {
    docopt.parse "$U" add http://x
    V=x
    assert_ok 'docopt.value --tag V'
    docopt.value --tag V;  assert_eq '' "$V"
}

test_printed() {
    docopt.parse "$U" add http://x --speed=3
    assert_eq 3 "$(docopt.value --speed)"
    assert_eq "$(printf 'a\nb')" "$(docopt.parse "$U" ship new a b; docopt.value '<name>')"
}

test_unknown_key() {
    docopt.parse "$U" add http://x
    V=x
    assert_rc 1 'docopt.value nosuch V'
    docopt.value nosuch V;  assert_eq '' "$V"
    run 'docopt.value nosuch'
    assert_empty "$OUT"
}

test_wrong_arguments() {
    assert_rc 2 'docopt.value'
    assert_rc 2 'docopt.value a b c'
    assert_rc 2 "docopt.value add 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    docopt.parse "$U" add http://x --speed=7
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 500 'docopt.value --speed V'
}

test_var_reads_the_named_map() {
    docopt.parse "$U" add http://x
    docopt.parse --var ARGS "$U" ship new a b
    assert_eq "$(printf 'a\nb')" "$(docopt.value --var ARGS '<name>')" "list from ARGS"
    docopt.value --var=ARGS '<name>,#' _v; assert_eq 2 "$_v" "--var=ARGS with OUTVAR"
    docopt.value '<url>' _v;               assert_eq http://x "$_v" "DOCOPT is left alone"
    assert_rc 1 'docopt.value --var ARGS nosuch _v'
    _plain=x
    assert_rc 2 'docopt.value --var _plain ship'
    assert_rc 2 'docopt.value --var NOSUCHMAP ship'
    assert_rc 2 'docopt.value --var'
    assert_rc 2 'docopt.value --var ARGS'
}
