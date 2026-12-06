# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.join

test_parts_joined_with_one_slash() {
    fs.path.join -v r a b c;        assert_eq a/b/c "$r"
    fs.path.join -v r a/ b;         assert_eq a/b "$r"
    fs.path.join -v r /usr lib;     assert_eq /usr/lib "$r"
    fs.path.join -v r / a;          assert_eq /a "$r"
}

test_absolute_part_restarts() {
    fs.path.join -v r a /b c;       assert_eq /b/c "$r"
}

test_empty_parts_skipped() {
    fs.path.join -v r '' a '' b;    assert_eq a/b "$r"
}

test_not_normalised() {
    fs.path.join -v r a ../b ./c;   assert_eq a/../b/./c "$r"
}

test_spaces_kept() {
    fs.path.join -v r 'x y' 'z w';  assert_eq 'x y/z w' "$r"
}

test_prints_without_v() {
    assert_out a/b "fs.path.join a b"
}

test_dash_dash_ends_options() {
    fs.path.join -v r -- -a b;      assert_eq -a/b "$r"
}

test_all_empty() {
    r=x
    assert_rc 1 "fs.path.join -v r '' ''"
    fs.path.join -v r ''
    assert_eq "" "$r"
    assert_rc 1 "fs.path.join"
}

test_bad_arguments() {
    assert_rc 2 "fs.path.join -v 'bad name' a"
    assert_rc 2 "fs.path.join -x a"
    assert_rc 2 "fs.path.join -v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'fs.path.join -v v /usr local lib'
}
