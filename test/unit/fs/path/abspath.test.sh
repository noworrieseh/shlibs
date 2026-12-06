# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path

test_relative_path_gets_the_working_directory() {
    fs.path.abspath rel r
    assert_eq "$PWD/rel" "$r"
}

test_dot_and_dotdot_are_resolved_lexically() {
    fs.path.abspath 'a/../b' r;        assert_eq "$PWD/b" "$r" "a/../b"
    fs.path.abspath './x/../y' r;      assert_eq "$PWD/y" "$r" "./x/../y"
    fs.path.abspath 'a/b/' r;          assert_eq "$PWD/a/b" "$r" "a/b/"
    fs.path.abspath '.' r;             assert_eq "$PWD" "$r" "."
}

test_absolute_path_is_normalized() {
    fs.path.abspath '/a/./b//c/..' r;  assert_eq /a/b "$r" "/a/./b//c/.."
    fs.path.abspath '/..' r;           assert_eq / "$r" "/.."
    fs.path.abspath '/a/b/../../..' r; assert_eq / "$r" "/a/b/../../.."
}

# was wrong in the portable version (bash3, sh): the empty component of // was taken as the parent
test_double_slash_before_dotdot() {
    fs.path.abspath '/a//../b' r;      assert_eq /b "$r" "/a//../b"
    fs.path.abspath '/a//b' r;         assert_eq /a/b "$r" "/a//b"
    fs.path.abspath '//a' r;           assert_eq /a "$r" "//a"
}

test_dot_names_are_ordinary_components() {
    fs.path.abspath '/a/.hidden/./x' r; assert_eq /a/.hidden/x "$r"
    fs.path.abspath '/a/...' r;         assert_eq /a/... "$r"
}

test_symlinks_are_not_resolved() {
    mkdir real && ln -s real link
    fs.path.abspath link r
    assert_eq "$PWD/link" "$r"
}

test_prints_without_output_variable() {
    assert_out "$PWD/rel" "fs.path.abspath rel"
}

test_empty_path_fails() {
    assert_rc 1 "fs.path.abspath ''"
}

test_name_with_spaces() {
    fs.path.abspath 'sp ace/../z' r
    assert_eq "$PWD/z" "$r"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "fs.path.abspath x 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'fs.path.abspath a/./b/../c v'
}
