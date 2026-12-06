# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path

test_trailing_slashes_removed() {
    fs.path.trimslash 'a///' r
    assert_eq "a" "$r"
    fs.path.trimslash 'a/b/' r
    assert_eq "a/b" "$r"
}

test_no_slash_unchanged() {
    fs.path.trimslash 'abc' r
    assert_eq "abc" "$r"
}

test_inner_slashes_kept() {
    fs.path.trimslash 'a//b/' r
    assert_eq "a//b" "$r"
}

test_root_stays_root() {
    fs.path.trimslash '/' r
    assert_eq "/" "$r"
    fs.path.trimslash '///' r
    assert_eq "/" "$r"
}

test_name_with_spaces() {
    fs.path.trimslash 'my dir/' r
    assert_eq "my dir" "$r"
}

test_empty_path_fails() {
    assert_rc 1 "fs.path.trimslash ''"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "fs.path.trimslash a/ 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'fs.path.trimslash a/b/// v'
}
