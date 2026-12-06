# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.path

# A throwaway library under $TEST_DIR/lib, found through SHLIBS_LIB.
__spa_lib() {
    mkdir -p "$TEST_DIR/lib/pk" "$TEST_DIR/lib/bare"
    printf 'default\n' > "$TEST_DIR/lib/pk/mod"
    printf 'only\n' > "$TEST_DIR/lib/pk/only.$SHLIBS_SHELL_INT"
    printf 'init\n' > "$TEST_DIR/lib/pk/__init__"
    printf 'client\n' > "$TEST_DIR/lib/pk/_client"
}

test_the_file_of_a_module() {
    __spa_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.path pk.mod f
    assert_eq "0 $TEST_DIR/lib/pk/mod" "$? $f"
}

# a module's name may start with an underscore: lib/ext/tool/gnutls/_client
test_a_private_name() {
    __spa_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.path pk._client f
    assert_eq "$TEST_DIR/lib/pk/_client" "$f"
}

test_a_module_with_only_a_variant_gives_the_one_for_this_shell() {
    __spa_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.path pk.only f
    assert_eq "$TEST_DIR/lib/pk/only.$SHLIBS_SHELL_INT" "$f"
}

test_a_package_gives_its_init() {
    __spa_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.path pk f
    assert_eq "$TEST_DIR/lib/pk/__init__" "$f"
}

# the path is a real file that can be run or read by another process
test_the_path_can_be_run() {
    __spa_lib
    printf 'echo ran\n' > "$TEST_DIR/lib/pk/prog"
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.path pk.prog f
    run 'sh "$f"'
    assert_eq 0 "$RC"
    assert_eq "ran
" "$OUT"
}

test_nothing_there_is_status_1_and_the_variable_is_left_alone() {
    __spa_lib
    local SHLIBS_LIB=$TEST_DIR/lib
    f=keep
    shlibs.path pk.nope f
    assert_eq "1 keep" "$? $f"
    shlibs.path bare f
    assert_eq "1 keep" "$? $f"
}

test_errors_are_status_2() {
    assert_rc 2 'shlibs.path'
    assert_rc 2 'shlibs.path pk.mod'
    assert_rc 2 'shlibs.path "a b" f'
    assert_rc 2 'shlibs.path "../x" f'
    assert_rc 2 'shlibs.path pk.mod "a b"'
}

test_the_real_library() {
    shlibs.path ext.tool.gnutls._client f
    assert_eq 0 "$?"
    assert_file "$f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 700 300 'shlibs.path shlibs.retvar f'
}
