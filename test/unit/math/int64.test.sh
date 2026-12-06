# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math.int64

test_values() {
    for p in 0:0 -0:0 +7:7 007:7 -5:-5 9223372036854775807:9223372036854775807 \
             -9223372036854775807:-9223372036854775807 '-9223372036854775808:(-9223372036854775807-1)' \
             '9223372036854775808:(-9223372036854775807-1)' 9223372036854775809:-9223372036854775807 \
             18446744073709551615:-1 18446744073709551614:-2 12345678901234567890:-6101065172474983726; do
        math.int64 "${p%%:*}" r; assert_eq "${p#*:}" "$r" "${p%%:*}"
    done
}
test_reads_back() {
    # every result is a number to the shell's own arithmetic, the lowest one included
    math.int64 -9223372036854775808 r; assert_eq 1 $(( $r < 0 && $r - 1 > 0 ))
    math.int64 18446744073709551615 r; assert_eq -1 $(( $r ))
}
test_errors() {
    for v in 18446744073709551616 -9223372036854775809 99999999999999999999999 '' - x 1.5 0x10 '1 2'; do
        assert_rc 1 "math.int64 '$v' r" "[$v]"
    done
    r=stale; math.int64 x r; assert_eq '' "$r" "emptied"
    assert_rc 2 'math.int64'; assert_rc 2 'math.int64 1 2 3'; assert_rc 2 'math.int64 1 "bad name"'
}
test_print() { assert_out -1 'math.int64 18446744073709551615'; }
test_perf() { assert_perf 500 200 'math.int64 18446744073709551615 r'; }
