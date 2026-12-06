# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.map

test_function_calls_its_target() {
    shlibs.map myecho echo
    assert_out "hi there" 'myecho hi there'
}

test_unknown_target_makes_a_stub() {
    shlibs.map nothing unknown
    assert_ok 'nothing'
}

test_arguments_with_spaces_are_kept() {
    shlibs.map count_args printf
    run "count_args '%s|' 'a b' c"
    assert_eq "a b|c|" "$OUTL"
}

test_empty_arguments_are_kept() {
    shlibs.map count_empties printf
    run "count_empties '%s|' '' x"
    assert_eq "|x|" "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 200 'shlibs.map myecho echo'
}
