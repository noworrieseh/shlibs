# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.exists

# A throwaway library under $TEST_DIR/lib, found through SHLIBS_LIB:
#   pk/            a package;  pk/mod, pk/both, pk/both.bash: modules;  pk/only.zsh, pk/only.bash: variants only
#   deprecated/old/thing: a module in the deprecated area
__sex_lib() {
    mkdir -p "$TEST_DIR/lib/pk" "$TEST_DIR/lib/deprecated/old"
    : > "$TEST_DIR/lib/pk/mod"
    : > "$TEST_DIR/lib/pk/both"
    : > "$TEST_DIR/lib/pk/both.bash"
    : > "$TEST_DIR/lib/pk/only.zsh"
    : > "$TEST_DIR/lib/pk/only.bash"
    : > "$TEST_DIR/lib/deprecated/old/thing"
}

test_a_package() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.exists pk k
    assert_eq "0 package" "$? $k"
}

test_a_module() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.exists pk.mod k
    assert_eq "0 module" "$? $k"
    shlibs.exists pk.both k
    assert_eq "0 module" "$? $k"
}

# the library holds the module even when this shell would not load it
test_a_module_with_variants_only_counts_in_any_shell() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.exists pk.only k
    assert_eq "0 module" "$? $k"
}

test_the_deprecated_area_is_searched() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.exists old k
    assert_eq "0 package" "$? $k"
    shlibs.exists old.thing k
    assert_eq "0 module" "$? $k"
}

test_not_there_is_status_1_and_an_empty_kind() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    k=stale
    shlibs.exists pk.nope k
    assert_eq "1 []" "$? [$k]"
    k=stale
    shlibs.exists nolib k
    assert_eq "1 []" "$? [$k]"
}

test_without_a_kind_variable_only_the_status_tells() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    assert_rc 0 'shlibs.exists pk.mod'
    assert_rc 1 'shlibs.exists pk.nope'
}

test_a_module_is_not_found_by_part_of_its_name() {
    __sex_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    assert_rc 1 'shlibs.exists pk.mo'
    assert_rc 1 'shlibs.exists p'
    assert_rc 1 'shlibs.exists pk.mod.x'
}

test_a_name_that_is_not_a_dotted_name_is_status_2() {
    assert_rc 2 'shlibs.exists ""'
    assert_rc 2 'shlibs.exists ".a"'
    assert_rc 2 'shlibs.exists "a."'
    assert_rc 2 'shlibs.exists "a..b"'
    assert_rc 2 'shlibs.exists "a b"'
    assert_rc 2 'shlibs.exists "../x"'
    assert_rc 2 'shlibs.exists "a/b"'
}

test_a_bad_kind_variable_is_status_2() {
    assert_rc 2 'shlibs.exists data "a b"'
    assert_rc 2 'shlibs.exists data 1x'
}

test_the_real_library() {
    shlibs.exists data k
    assert_eq "0 package" "$? $k"
    shlibs.exists str.sub k
    assert_eq "0 module" "$? $k"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 350 500 'shlibs.exists str.sub k'
}
