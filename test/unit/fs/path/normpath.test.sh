# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.normpath

check() { fs.path.normpath "$1" r; assert_eq "$2" "$r" "normpath $1"; }

test_absolute_paths() {
    check /a/b/c /a/b/c
    check /a/./b/../c /a/c
    check //a///b// /a/b
    check /.. /
    check /../a /a
    check / /
    check /a/b/../.. /
}

test_relative_paths_stay_relative() {
    check a/b a/b
    check ./a a
    check a/.. .
    check . .
    check ./ .
    check a/../../b ../b
    check ../../a ../../a
    check ../a/../.. ../..
}

test_dot_names_are_ordinary_components() {
    check .hidden/x .hidden/x
    check a/.../b a/.../b
    check a/..b/c a/..b/c
}

test_symlinks_are_not_resolved() {
    mkdir -p real/sub && ln -s real/sub link
    check link/.. .
}

test_names_with_spaces_and_glob_characters() {
    check 'x y/./*/../z' 'x y/z'
    check 'a/[b]/c' 'a/[b]/c'
}

test_prints_without_output_variable() {
    assert_out a/c "fs.path.normpath a/b/../c"
}

test_output_variable_may_have_a_temporary_name() {
    fs.path.normpath /a/../b __pn_out
    assert_eq /b "$__pn_out"
}

test_bad_arguments() {
    assert_rc 1 "fs.path.normpath ''"
    assert_rc 2 "fs.path.normpath a 'bad name'"
}

test_no_globals_left() {
    fs.path.normpath /a/b/../c r
    assert_eq "" "${__pn_in-}${__pn_out-}${__pn_abs-}${__pn_c-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.path.normpath /usr/local/./lib/../share/man v'
}
