# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.commonpath

test_absolute() {
    fs.path.commonpath -v r /usr/lib /usr/local/lib;   assert_eq /usr "$r"
    fs.path.commonpath -v r /usr/lib /usr/libexec;     assert_eq /usr "$r"
    fs.path.commonpath -v r /a/b/c /a/b/c/d /a/b/x;    assert_eq /a/b "$r"
    fs.path.commonpath -v r /a /b;                     assert_eq / "$r"
    fs.path.commonpath -v r /a/b;                      assert_eq /a/b "$r"
    fs.path.commonpath -v r //a/./b/ /a/b/c;           assert_eq /a/b "$r"
}

test_relative() {
    fs.path.commonpath -v r a/b/c a/b/d;               assert_eq a/b "$r"
    r=x
    assert_rc 1 "fs.path.commonpath -v r a b"
    fs.path.commonpath -v r a b
    assert_eq "" "$r"
}

test_prints_without_v() {
    assert_out /a "fs.path.commonpath /a/b /a/c"
}

test_mixed_absolute_and_relative() {
    assert_rc 2 "fs.path.commonpath /a a"
    assert_rc 2 "fs.path.commonpath a /a"
}

test_bad_arguments() {
    assert_rc 1 "fs.path.commonpath"
    assert_rc 1 "fs.path.commonpath /a ''"
    assert_rc 2 "fs.path.commonpath -v 'bad name' /a"
    assert_rc 2 "fs.path.commonpath -x /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 500 'fs.path.commonpath -v v /usr/local/lib /usr/local/share /usr/lib'
}
