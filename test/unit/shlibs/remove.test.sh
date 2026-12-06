# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.remove

# This deletes files: every test works in a throwaway library under $TEST_DIR and checks that it does
# before it removes anything.  ext.fs.remove is imported from the real library first: the throwaway
# one does not have it.
__srm_lib() {
    shlibs.import ext.fs.remove
    mkdir -p "$TEST_DIR/lib/pk/sub" "$TEST_DIR/lib/other" "$TEST_DIR/lib/deprecated/old"
    : > "$TEST_DIR/lib/pk/mod"
    : > "$TEST_DIR/lib/pk/mod.bash"
    : > "$TEST_DIR/lib/pk/mod.zsh"
    : > "$TEST_DIR/lib/pk/mod.sh"
    : > "$TEST_DIR/lib/pk/keep"
    : > "$TEST_DIR/lib/pk/sub/inner"
    : > "$TEST_DIR/lib/other/file"
    : > "$TEST_DIR/lib/deprecated/old/thing"
}

__srm_guard() {
    case $SHLIBS_LIB in "$TEST_DIR"/*) return 0 ;; esac
    fail "SHLIBS_LIB is not the throwaway library: $SHLIBS_LIB"
    return 1
}

test_a_package_is_removed_with_what_is_below_it() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    shlibs.remove pk
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/pk"
    assert_file "$TEST_DIR/lib/other/file"
}

test_a_module_is_removed_with_all_its_variants_and_nothing_else() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    shlibs.remove pk.mod
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/pk/mod"
    assert_no_file "$TEST_DIR/lib/pk/mod.bash"
    assert_no_file "$TEST_DIR/lib/pk/mod.zsh"
    assert_no_file "$TEST_DIR/lib/pk/mod.sh"
    assert_file "$TEST_DIR/lib/pk/keep"
    assert_file "$TEST_DIR/lib/pk/sub/inner"
}

test_a_nested_package() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    shlibs.remove pk.sub
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/pk/sub"
    assert_file "$TEST_DIR/lib/pk/mod"
}

test_the_deprecated_area_is_searched() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    shlibs.remove old
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/deprecated/old"
}

test_not_installed_is_status_1_and_nothing_is_removed() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    shlibs.remove nolib
    assert_eq 1 "$?"
    shlibs.remove pk.nope
    assert_eq 1 "$?"
    assert_file "$TEST_DIR/lib/pk/mod"
    assert_file "$TEST_DIR/lib/other/file"
}

# a name is a dotted name: it cannot reach outside the library
test_a_name_that_is_not_a_dotted_name_is_status_2() {
    __srm_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    __srm_guard || return
    : > "$TEST_DIR/outside"
    assert_rc 2 'shlibs.remove ""'
    assert_rc 2 'shlibs.remove ".."'
    assert_rc 2 'shlibs.remove "../outside"'
    assert_rc 2 'shlibs.remove "pk/mod"'
    assert_rc 2 'shlibs.remove "a b"'
    assert_file "$TEST_DIR/outside"
    assert_file "$TEST_DIR/lib/pk/mod"
}

# ---- performance ------------------------------------------------------------

# the failing case: nothing is deleted
test_perf() {
    assert_perf 1000 500 'shlibs.remove nolib.nofunc'
}
