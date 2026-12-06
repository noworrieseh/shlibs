# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.type

check() { fs.file.type "$1" r; assert_eq "$2" "$r" "type $1"; }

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
    fs.file.type nosuch r
    assert_eq 1 $?
    assert_eq missing "$r"
    assert_rc 1 "fs.file.type ''"
}

test_prints() {
    mkdir d
    assert_out dir "fs.file.type d"
}

test_bad_outvar() {
    assert_rc 2 "fs.file.type . 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f
    assert_perf 250 500 'fs.file.type f v'
}
