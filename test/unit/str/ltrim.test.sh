# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.ltrim

test_leading_only() { assert_out "a b  " "str.ltrim '   a b  '"; }
test_tabs_and_newlines() { str.ltrim "$(printf '\t\n x')" v; assert_eq x "$v"; }
test_all_white_space() { assert_out "" "str.ltrim '   '"; }
test_bad_output_variable_name() { assert_rc 2 "str.ltrim a 'bad name'"; }

test_utf8_unicode_white_space() {
    LC_ALL=en_US.UTF-8
    str.ltrim "$(printf '\302\240\343\200\200 é\302\240')" a
    unset LC_ALL
    assert_eq "é$(printf '\302\240')" "$a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 17 us
    assert_perf 100 500 "str.ltrim '   a b  ' v"
}
