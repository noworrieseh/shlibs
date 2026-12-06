# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: regex.frombre

check() { regex.frombre "$1" r; assert_eq "$2" "$r" "frombre $1"; }

test_translation() {
    check 'a\(b\)c' 'a(b)c'
    check 'a\{2,3\}' 'a{2,3}'
    check 'a+b?c|d' 'a\+b\?c\|d'
    check 'x{1}' 'x\{1\}'
    check '*a' '\*a'
    check '^*a' '^\*a'
    check '\(*a\)' '(\*a)'
    check 'a*' 'a*'
    check '^a^b$c$' '^a\^b\$c$'
    check '[a+(]' '[a+(]'
    check '[]a]' '[]a]'
    check '[^]a]' '[^]a]'
    check '[[:alpha:]]+' '[[:alpha:]]\+'
    check 'a\.b' 'a\.b'
    check 'a\|b' 'a|b'
}

test_back_references_are_refused() {
    assert_rc 2 "regex.frombre '\\(a\\)\\1'"
    assert_rc 2 "regex.frombre 'a\\<b'"
    assert_rc 2 "regex.frombre 'a\\wb'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 200 'regex.frombre "^\(ab\)*c\{2\}$" v'
}
