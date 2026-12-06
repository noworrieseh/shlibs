# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: var.get

test_prints_the_value() {
    color=blue
    assert_out blue 'var.get color'
}

test_into_variable() {
    color=blue
    var.get color r
    assert_eq 0 "$?"
    assert_eq blue "$r"
}

test_empty_but_set_is_status_0() {
    e=
    var.get e r
    assert_eq 0 "$?"
    assert_eq '' "$r"
}

test_unset_is_status_1_and_empty() {
    unset nope
    r=stale
    var.get nope r
    assert_eq 1 "$?"
    assert_eq '' "$r" "OUTVAR is cleared"
    assert_rc 1 'var.get nope'
}

test_value_is_never_evaluated() {
    v='$(touch ran) `touch ran2` $HOME *'
    var.get v r
    assert_eq "$v" "$r"
    assert_no_file ran
    assert_no_file ran2
}

test_spaces_and_newlines_survive() {
    v="a  b
c "
    var.get v r
    assert_eq "$v" "$r"
}

test_reads_a_callers_local() {
    f() { local mine=inside; var.get mine r; echo "$r"; }
    assert_out inside 'f'
}

test_bad_names_are_status_2() {
    assert_rc 2 'var.get 1bad'
    assert_rc 2 'var.get ""'
    assert_rc 2 "var.get 'x;touch ran'"
    assert_rc 2 'var.get HOME a-b'
    assert_no_file ran
}

# ---- performance ------------------------------------------------------------

test_perf() {
    color=blue
    assert_perf 50 200 'var.get color r'
}
