# import: path.commonpath

test_absolute() {
    path.commonpath -v r /usr/lib /usr/local/lib;   assert_eq /usr "$r"
    path.commonpath -v r /usr/lib /usr/libexec;     assert_eq /usr "$r"
    path.commonpath -v r /a/b/c /a/b/c/d /a/b/x;    assert_eq /a/b "$r"
    path.commonpath -v r /a /b;                     assert_eq / "$r"
    path.commonpath -v r /a/b;                      assert_eq /a/b "$r"
    path.commonpath -v r //a/./b/ /a/b/c;           assert_eq /a/b "$r"
}

test_relative() {
    path.commonpath -v r a/b/c a/b/d;               assert_eq a/b "$r"
    r=x
    assert_rc 1 "path.commonpath -v r a b"
    path.commonpath -v r a b
    assert_eq "" "$r"
}

test_prints_without_v() {
    assert_out /a "path.commonpath /a/b /a/c"
}

test_mixed_absolute_and_relative() {
    assert_rc 2 "path.commonpath /a a"
    assert_rc 2 "path.commonpath a /a"
}

test_bad_arguments() {
    assert_rc 1 "path.commonpath"
    assert_rc 1 "path.commonpath /a ''"
    assert_rc 2 "path.commonpath -v 'bad name' /a"
    assert_rc 2 "path.commonpath -x /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 500 'path.commonpath -v v /usr/local/lib /usr/local/share /usr/lib'
}
