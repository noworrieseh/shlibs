# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.text

# A throwaway library under $TEST_DIR/lib, found through SHLIBS_LIB.
__stx_lib() {
    mkdir -p "$TEST_DIR/lib/pk"
    printf 'one\n  two  \nthree\n' > "$TEST_DIR/lib/pk/mod"
    printf 'default\n' > "$TEST_DIR/lib/pk/both"
    printf 'variant\n' > "$TEST_DIR/lib/pk/both.$SHLIBS_SHELL_INT"
    printf 'only this shell\n' > "$TEST_DIR/lib/pk/only.$SHLIBS_SHELL_INT"
    printf 'the init\n' > "$TEST_DIR/lib/pk/__init__"
    mkdir -p "$TEST_DIR/lib/bare"
}

test_the_text_of_a_module() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.text pk.mod t
    assert_eq 0 "$?"
    assert_eq "one
  two  
three
" "$t"
}

test_printed_without_an_extra_newline() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    run 'shlibs.text pk.mod'
    assert_eq 0 "$RC"
    assert_eq "one
  two  
three
" "$OUT"
}

test_a_module_gives_its_default_file_not_a_variant() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.text pk.both t
    assert_eq "default
" "$t"
}

test_a_module_with_only_a_variant_gives_the_one_for_this_shell() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.text pk.only t
    assert_eq "only this shell
" "$t"
}

test_a_package_gives_its_init() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.text pk t
    assert_eq "the init
" "$t"
}

test_a_last_line_without_a_newline_is_kept_and_ended() {
    __stx_lib
    printf 'no newline' > "$TEST_DIR/lib/pk/bare"
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.text pk.bare t
    assert_eq "no newline
" "$t"
}

test_nothing_there_is_status_1_and_the_variable_is_left_alone() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    t=keep
    shlibs.text pk.nope t
    assert_eq "1 keep" "$? $t"
    t=keep
    shlibs.text nolib t
    assert_eq "1 keep" "$? $t"
}

test_a_package_without_an_init_is_status_1() {
    __stx_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    assert_rc 1 'shlibs.text bare'
}

test_errors_are_status_2() {
    assert_rc 2 'shlibs.text'
    assert_rc 2 'shlibs.text ""'
    assert_rc 2 'shlibs.text "a b"'
    assert_rc 2 'shlibs.text "../x"'
    assert_rc 2 'shlibs.text data.map "a b"'
}

# the same text as the file, for a real module
test_the_real_library() {
    shlibs.text cmd.curl t
    assert_eq "0" "$?"
    assert_eq "$(cat "$SHLIBS_LIB/cmd/curl"; printf x)" "${t}x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2000 300 'shlibs.text shlibs.retvar t'
}
