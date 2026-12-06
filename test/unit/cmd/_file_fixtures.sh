# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) shared fixtures, copied into each test's scratch directory
make_fixtures() {
    seq 1 25 > nl.txt
    printf 'one\ntwo\nthree\nfour\nfive' > nonl.txt
    : > empty.txt
    cp nl.txt 'sp ace.txt'
    printf 'Alpha foo\nbeta Foo\ngamma\nfoo.bar\nDELTA FOO\n' > g.txt
}

# same_out 'reference command' 'command under test'
same_out() {
    run "$1"; _e=$OUT; _erc=$RC
    run "$2"
    assert_eq "$_e" "$OUT" "$2"
}
