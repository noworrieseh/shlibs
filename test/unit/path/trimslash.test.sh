# import: path

test_trailing_slashes_removed() {
    path.trimslash 'a///' r
    assert_eq "a" "$r"
    path.trimslash 'a/b/' r
    assert_eq "a/b" "$r"
}

test_no_slash_unchanged() {
    path.trimslash 'abc' r
    assert_eq "abc" "$r"
}

test_inner_slashes_kept() {
    path.trimslash 'a//b/' r
    assert_eq "a//b" "$r"
}

test_root_stays_root() {
    path.trimslash '/' r
    assert_eq "/" "$r"
    path.trimslash '///' r
    assert_eq "/" "$r"
}

test_name_with_spaces() {
    path.trimslash 'my dir/' r
    assert_eq "my dir" "$r"
}

test_invalid_variable_name_rejected() {
    xfail_on "bash3 sh" "the portable trimslash (bash3, sh) returns 0 for an invalid output variable name"
    assert_rc 2 "path.trimslash a/ 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'path.trimslash a/b/// v'
}
