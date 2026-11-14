# import: path.stem

check() { path.stem "$1" r; assert_eq "$2" "$r" "stem $1"; }

test_stem() {
    check a/b.txt b
    check a.tar.gz a.tar
    check a a
    check .bashrc .bashrc
    check .config.bak .config
    check a/b/ b
    check / ''
    check 'x y/z w.md' 'z w'
}

test_bad_arguments() {
    assert_rc 1 "path.stem ''"
    assert_rc 2 "path.stem a 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'path.stem /a/b/c.tar.gz v'
}
