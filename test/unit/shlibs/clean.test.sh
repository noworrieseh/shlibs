# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.clean

# This deletes a whole library: every test works in a throwaway one under $TEST_DIR and checks that it
# does before it cleans.  ext.fs.remove is imported from the real library first: the throwaway one does
# not have it.
__scl_lib() {
    shlibs.import ext.fs.remove
    mkdir -p "$TEST_DIR/lib/pk/sub"
    : > "$TEST_DIR/lib/pk/mod"
    : > "$TEST_DIR/lib/pk/sub/inner"
    : > "$TEST_DIR/sibling"
}

__scl_guard() {
    case $SHLIBS_LIB in "$TEST_DIR"/*) return 0 ;; esac
    fail "SHLIBS_LIB is not the throwaway library: $SHLIBS_LIB"
    return 1
}

test_the_whole_library_is_deleted_and_nothing_next_to_it() {
    __scl_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __scl_guard || return
    shlibs.clean
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib"
    assert_file "$TEST_DIR/sibling"
}

test_a_library_that_is_not_there_is_clean_already() {
    local SHLIBS_LIB=$TEST_DIR/never-made
    __scl_guard || return
    shlibs.clean
    assert_eq 0 "$?"
}

test_no_library_to_clean_is_status_2_and_nothing_is_deleted() {
    __scl_lib
    local SHLIBS_LIB=
    shlibs.clean
    assert_eq 2 "$?"
    SHLIBS_LIB=/
    shlibs.clean
    assert_eq 2 "$?"
    assert_file "$TEST_DIR/lib/pk/mod"
    assert_file "$TEST_DIR/sibling"
}

# ---- performance ------------------------------------------------------------

# a library that is not there: nothing is deleted
test_perf() {
    local SHLIBS_LIB=$TEST_DIR/never-made
    assert_perf 60 500 'shlibs.clean'
}
