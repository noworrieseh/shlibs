# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.wc

setup() {
    printf 'a\0b\351\nc d\n  e\t f\r\n' >bin
    printf 'one two\nthree\n' >text
    printf 'no newline' >nonl
    printf 'x\0y \0 z' >nulword
    : >empty
}
test_output_matches_wc() {
    for o in '' -l -w -c -lw -lc -wc -lwc '-l -c'; do
        for f in text nonl bin empty; do
            assert_eq "$(LC_ALL=C wc $o $f)" "$(cmd.wc $o $f)" "wc $o $f"
        done
        assert_eq "$(LC_ALL=C wc $o text nonl empty)" "$(cmd.wc $o text nonl empty)" "wc $o three files"
        assert_eq "$(LC_ALL=C wc $o <text)" "$(cmd.wc $o <text)" "wc $o stdin"
    done
}
test_var_counts_only() {
    cmd.wc --var n -c bin; assert_eq 17 "$n"
    cmd.wc --var n -l nonl; assert_eq 0 "$n" "a last line without a newline is not counted"
    cmd.wc --var n -w nulword
    assert_eq "$(LC_ALL=C wc -w <nulword | tr -d ' ')" "$n" "a NUL: part of a word for BSD wc (3), skipped by GNU wc (2)"
    cmd.wc --var n text; assert_eq '2 3 14' "$n"
    printf 'a b\nc\n' | { cmd.wc --var n -w; echo "$n"; } >out; assert_eq 3 "$(cat out)"
}
test_glob_characters_are_words_not_patterns() { printf '* ?\n' >g; : >other; cmd.wc --var n -w g; assert_eq 2 "$n"; }
test_missing_file() { assert_rc 1 "cmd.wc -l missing 2>/dev/null"; assert_rc 1 "cmd.wc -l . 2>/dev/null"; }
test_unsupported() {
    assert_rc 2 "cmd.wc -m text 2>/dev/null"
    assert_rc 2 "cmd.wc -L text 2>/dev/null"
    assert_rc 2 "cmd.wc --var 'bad name' -l text"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=25000 _n=20 ;;   # POSIX sh cannot read NUL bytes: runs wc
        ksh) _budget=10000 _n=200 ;; # nor can ksh93: runs wc, about 2.3 ms
        *) _budget=1000 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "cmd.wc --var n -l text"
}
