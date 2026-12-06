# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.split

check() { fs.path.split "$1" d b; assert_eq "$2|$3" "$d|$b" "split $1"; }

test_split() {
    check /a/b/c.txt /a/b c.txt
    check a/b/ a b
    check a . a
    check / / /
    check /a / a
    check 'x y/z w' 'x y' 'z w'
}

test_bad_arguments() {
    assert_rc 1 "fs.path.split '' d b"
    assert_rc 2 "fs.path.split a d"
    assert_rc 2 "fs.path.split a 'bad name' b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'fs.path.split /a/b/c.txt d b'
}
