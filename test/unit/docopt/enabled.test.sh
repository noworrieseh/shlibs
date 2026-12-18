# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map

U='Usage:
  prog list [--verbose] [-v...]
  prog add <url> [--force]

Options:
  --verbose   talk
  --force     overwrite
  -v          more'

test_command_given() {
    docopt.parse "$U" list --verbose
    assert_ok 'docopt.enabled list'
    assert_ok 'docopt.enabled --verbose'
}

test_command_not_given() {
    docopt.parse "$U" list
    assert_rc 1 'docopt.enabled add'
    assert_rc 1 'docopt.enabled --verbose'
    assert_rc 1 'docopt.enabled --force'
}

test_value_or_count_is_not_enabled() {
    docopt.parse "$U" add http://x
    assert_ok 'docopt.enabled add'
    assert_rc 1 'docopt.enabled "<url>"'
    docopt.parse "$U" list -v -v
    assert_rc 1 'docopt.enabled -v'
}

test_unknown_key() {
    docopt.parse "$U" list
    assert_rc 1 'docopt.enabled nosuch'
}

test_follows_the_last_parse() {
    docopt.parse "$U" list
    assert_ok 'docopt.enabled list'
    docopt.parse "$U" add http://x
    assert_rc 1 'docopt.enabled list'
}

test_wrong_arguments() {
    assert_rc 2 'docopt.enabled'
    assert_rc 2 'docopt.enabled list add'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    docopt.parse "$U" list
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'docopt.enabled list'
}

test_var_reads_the_named_map() {
    docopt.parse "$U" list
    docopt.parse --var ARGS "$U" list --verbose
    assert_ok 'docopt.enabled --var ARGS --verbose'
    assert_ok 'docopt.enabled --var=ARGS list'
    assert_rc 1 'docopt.enabled --var ARGS add'
    assert_rc 1 'docopt.enabled --verbose'
    _plain=x
    assert_rc 2 'docopt.enabled --var _plain list'
    assert_rc 2 'docopt.enabled --var NOSUCHMAP list'
    assert_rc 2 'docopt.enabled --var'
    assert_rc 2 'docopt.enabled --var ARGS'
}
