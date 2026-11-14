# import: file.type

check() { file.type "$1" r; assert_eq "$2" "$r" "type $1"; }

test_types() {
    : > f; mkdir d; ln -s f l; ln -s nowhere broken; mkfifo p
    check f file
    check d dir
    check l link
    check broken link
    check p fifo
    check /dev/null char
}

test_missing() {
    file.type nosuch r
    assert_eq 1 $?
    assert_eq missing "$r"
    assert_rc 1 "file.type ''"
}

test_prints() {
    mkdir d
    assert_out dir "file.type d"
}

test_bad_outvar() {
    assert_rc 2 "file.type . 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f
    assert_perf 250 500 'file.type f v'
}
