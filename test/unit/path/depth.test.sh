# import: path.depth

check() { path.depth "$1" r; assert_eq "$2" "$r" "depth $1"; }

test_depth() {
    check /a/b 2
    check a//b/ 2
    check / 0
    check . 0
    check ./a/./b 2
    check a/../b 3
    check 'x y/z' 2
}

test_bad_arguments() {
    assert_rc 1 "path.depth ''"
    assert_rc 2 "path.depth a 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'path.depth /usr/local/share/man v'
}
