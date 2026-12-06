# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.list

__sli_lib() {
    mkdir -p "$TEST_DIR/lib/aa" "$TEST_DIR/lib/bb" "$TEST_DIR/lib/cc"
    : > "$TEST_DIR/lib/zz"
}

test_one_library_per_line() {
    __sli_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    run 'shlibs.list'
    assert_eq 0 "$RC"
    assert_eq "aa
bb
cc
" "$OUT"
}

test_files_are_not_libraries() {
    __sli_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    run 'shlibs.list'
    case "$OUT" in *zz*) fail "a file was listed: $OUT" ;; esac
}

test_stored_in_a_variable_without_the_last_newline() {
    __sli_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.list l
    assert_eq "aa
bb
cc" "$l"
}

test_a_library_with_no_libraries_lists_nothing() {
    mkdir -p "$TEST_DIR/empty"
    local SHLIBS_LIB=$TEST_DIR/empty
    run 'shlibs.list'
    assert_eq 0 "$RC"
    assert_empty "$OUT"
    shlibs.list l
    assert_empty "$l"
}

test_a_bad_variable_name_is_status_2() {
    assert_rc 2 'shlibs.list "a b"'
}

test_the_real_library() {
    run 'shlibs.list'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "data
"
    assert_contains "$OUT" "str
"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'shlibs.list l'
}
