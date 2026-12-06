# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.relpath

check() { fs.path.relpath "$1" "$2" r; assert_eq "$3" "$r" "relpath $1 from $2"; }

test_relpath() {
    check /a/b/c /a/d ../b/c
    check /a/b /a/b .
    check /a/b/c /a b/c
    check /a /a/b/c ../..
    check /a/b / a/b
    check / /a/b ../..
    check /ab /a ../ab
    check /a//b/./c/ /a/b c
}

test_base_defaults_to_the_working_directory() {
    mkdir -p x/y
    fs.path.relpath x/y '' r;  assert_eq x/y "$r"
    assert_out x/y "fs.path.relpath x/y"
    cd x/y
    fs.path.relpath "$TEST_DIR" '' r; assert_eq ../.. "$r"
}

test_relative_arguments() {
    check a/b a/c ../b
    check a a .
}

test_bad_arguments() {
    assert_rc 1 "fs.path.relpath ''"
    assert_rc 2 "fs.path.relpath /a /b 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 500 'fs.path.relpath /usr/local/lib /usr/share/man v'
}
