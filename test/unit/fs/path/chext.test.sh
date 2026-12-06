# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.chext

check() { fs.path.chext "$1" "$2" r; assert_eq "$3" "$r" "chext $1 $2"; }

test_replace() {
    check a/b.txt gz a/b.gz
    check a/b.txt .gz a/b.gz
    check a.tar.gz bz2 a.tar.bz2
    check a.d/b md a.d/b.md
}

test_add() {
    check a md a.md
    check .bashrc .bak .bashrc.bak
    check dir/ tar dir.tar
}

test_remove() {
    check a/b.txt '' a/b
    check a '' a
}

test_bad_arguments() {
    assert_rc 1 "fs.path.chext '' x v"
    assert_rc 1 "fs.path.chext / x v"
    assert_rc 2 "fs.path.chext a b/c v"
    assert_rc 2 "fs.path.chext a b 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.path.chext /a/b/c.txt md v'
}
