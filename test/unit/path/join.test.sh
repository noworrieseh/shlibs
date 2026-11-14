# import: path.join

test_parts_joined_with_one_slash() {
    path.join -v r a b c;        assert_eq a/b/c "$r"
    path.join -v r a/ b;         assert_eq a/b "$r"
    path.join -v r /usr lib;     assert_eq /usr/lib "$r"
    path.join -v r / a;          assert_eq /a "$r"
}

test_absolute_part_restarts() {
    path.join -v r a /b c;       assert_eq /b/c "$r"
}

test_empty_parts_skipped() {
    path.join -v r '' a '' b;    assert_eq a/b "$r"
}

test_not_normalised() {
    path.join -v r a ../b ./c;   assert_eq a/../b/./c "$r"
}

test_spaces_kept() {
    path.join -v r 'x y' 'z w';  assert_eq 'x y/z w' "$r"
}

test_prints_without_v() {
    assert_out a/b "path.join a b"
}

test_dash_dash_ends_options() {
    path.join -v r -- -a b;      assert_eq -a/b "$r"
}

test_all_empty() {
    r=x
    assert_rc 1 "path.join -v r '' ''"
    path.join -v r ''
    assert_eq "" "$r"
    assert_rc 1 "path.join"
}

test_bad_arguments() {
    assert_rc 2 "path.join -v 'bad name' a"
    assert_rc 2 "path.join -x a"
    assert_rc 2 "path.join -v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'path.join -v v /usr local lib'
}
