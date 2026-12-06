# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.rtrim

test_trailing_only() { str.rtrim '   a b  ' v; assert_eq "   a b" "$v"; }
test_tabs_and_newlines() { str.rtrim "x$(printf ' \t\n.')" v; assert_eq "x$(printf ' \t\n.')" "$v" "nothing after the dot"; str.rtrim "x 	
" v; assert_eq x "$v"; }
test_all_white_space() { assert_out "" "str.rtrim '   '"; }
test_bad_output_variable_name() { assert_rc 2 "str.rtrim a 'bad name'"; }

test_utf8_unicode_white_space() {
    LC_ALL=en_US.UTF-8
    str.rtrim "$(printf '\302\240é \302\240\343\200\200')" a
    unset LC_ALL
    assert_eq "$(printf '\302\240')é" "$a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 17 us
    assert_perf 100 500 "str.rtrim '   a b  ' v"
}
