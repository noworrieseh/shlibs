# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.trim

test_trims_both_ends() { assert_out "a b" "str.trim '   a b  '"; }
test_tabs_and_newlines() { assert_out "x" "str.trim \"\$(printf '\\t x \\n')\""; }
test_nothing_to_trim() { assert_out "abc" "str.trim abc"; }
test_all_whitespace() { assert_out "" "str.trim '    '"; }

test_output_variable() { str.trim '  a b  ' v; assert_eq 'a b' "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.trim a 'bad name'"; }

test_utf8_unicode_white_space() {
    LC_ALL=en_US.UTF-8
    str.trim "$(printf '\343\200\200 x \302\240 é \302\240')" a
    str.trim "$(printf '\302\240é\343\200\200')" b
    unset LC_ALL
    assert_eq "$(printf 'x \302\240 é')" "$a" "inner white space is kept"
    assert_eq "é" "$b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 "str.trim '   a b  ' v"
}
