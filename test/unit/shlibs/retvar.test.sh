# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.retvar

test_sets_a_variable() {
    shlibs.retvar v hello
    assert_eq hello "$v"
}

test_value_with_spaces_and_globs() {
    shlibs.retvar v 'a  b * $HOME'
    assert_eq 'a  b * $HOME' "$v"
}

test_prints_with_newline_when_no_name() {
    run 'shlibs.retvar "" hello'
    assert_eq "hello
" "$OUT"
}

test_third_argument_suppresses_the_newline() {
    run 'shlibs.retvar "" hello 1'
    assert_eq "hello" "$OUT"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "shlibs.retvar 'bad name' x"
    assert_rc 2 "shlibs.retvar '1abc' x"
    assert_rc 2 "shlibs.retvar 'a-b' x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 1000 'shlibs.retvar v hello'
}
