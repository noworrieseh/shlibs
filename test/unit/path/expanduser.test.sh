# import: path.expanduser

test_home() {
    path.expanduser '~' r;          assert_eq "$HOME" "$r"
    path.expanduser '~/x y/z' r;    assert_eq "$HOME/x y/z" "$r"
}

test_named_user() {
    me=$(id -un)
    myhome=$(eval "echo ~$me")
    path.expanduser "~$me" r;       assert_eq "$myhome" "$r"
    path.expanduser "~$me/a" r;     assert_eq "$myhome/a" "$r"
}

test_unknown_user_is_left_alone() {
    path.expanduser '~nosuchuser-shlibs/a' r
    assert_eq 1 $?
    assert_eq '~nosuchuser-shlibs/a' "$r"
}

test_unsafe_name_never_expanded() {
    path.expanduser '~$(touch pwned)/a' r
    assert_eq 1 $?
    assert_eq '~$(touch pwned)/a' "$r"
    assert_fails "[ -e pwned ]"
}

test_other_paths_unchanged() {
    path.expanduser /a/~ r;         assert_eq /a/~ "$r"
    path.expanduser 'a~' r;         assert_eq 'a~' "$r"
}

test_bad_arguments() {
    assert_rc 1 "path.expanduser ''"
    assert_rc 2 "path.expanduser '~' 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'path.expanduser "~/bin" v'
}
