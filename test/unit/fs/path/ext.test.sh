# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.ext

check() { r=x; fs.path.ext "$1" r; assert_eq "$2" "$r" "ext $1"; }

test_extension() {
    check a/b.txt .txt
    check a.tar.gz .gz
    check a. .
    check dir.d/ .d
    check '/x y/z w.md' .md
}

test_no_extension() {
    check a ''
    check .bashrc ''
    check ..  ''
    check a.d/b ''
    check / ''
}

test_leading_dots_do_not_count() {
    check .config.bak .bak
    check ..a.b .b
}

test_status() {
    assert_ok "fs.path.ext a.txt"
    assert_fails "fs.path.ext a"
    assert_fails "fs.path.ext ''"
    assert_rc 2 "fs.path.ext a.txt 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'fs.path.ext /a/b/c.tar.gz v'
}
