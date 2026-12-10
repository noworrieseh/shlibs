# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.retvar

test_sets_a_variable() {
    shell.retvar v hello
    assert_eq hello "$v"
}

test_value_with_spaces_and_globs() {
    shell.retvar v 'a  b * $HOME'
    assert_eq 'a  b * $HOME' "$v"
}

test_prints_with_newline_when_no_name() {
    run 'shell.retvar "" hello'
    assert_eq "hello
" "$OUT"
}

test_third_argument_suppresses_the_newline() {
    run 'shell.retvar "" hello 1'
    assert_eq "hello" "$OUT"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "shell.retvar 'bad name' x"
    assert_rc 2 "shell.retvar '1abc' x"
    assert_rc 2 "shell.retvar 'a-b' x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 1000 'shell.retvar v hello'
}
