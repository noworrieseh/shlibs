# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.chr
# import: str.ord

test_ascii() { assert_out A "str.chr 65"; assert_out '%' "str.chr 37"; assert_out '\' "str.chr 92"; }
test_newline_is_kept() { str.chr 10 v; assert_eq "
" "$v"; }
test_round_trip_with_ord() {
    for n in 1 9 10 32 37 39 42 65 92 126 127 128 200 255; do
        str.chr $n c; str.ord "$c" o
        assert_eq $n "$o" "byte $n"
    done
}
test_bad_arguments() { assert_rc 2 "str.chr 0"; assert_rc 2 "str.chr 256"; assert_rc 2 "str.chr x"; assert_rc 2 "str.chr 65 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=1000 ;;   # the shell-code shlibs.printf: about 200 us
        *) _budget=500 ;;     # about 70 us
    esac
    assert_perf "$_budget" 500 "str.chr 65 v"
}
