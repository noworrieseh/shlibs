# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math.uint64
# import: math.int64

test_values() {
    for p in 0:0 7:7 9223372036854775807:9223372036854775807 -1:18446744073709551615 -2:18446744073709551614 \
             -9223372036854775807:9223372036854775809 -9223372036854775808:9223372036854775808 \
             '(-9223372036854775807-1):9223372036854775808' -6101065172474983726:12345678901234567890 -10:18446744073709551606; do
        math.uint64 "${p%:*}" r; assert_eq "${p##*:}" "$r" "${p%:*}"
    done
}
test_inverse_of_int64() {
    for u in 0 1 9223372036854775807 9223372036854775808 9223372036854775809 18446744073709551615 10000000000000000000; do
        math.int64 "$u" s; math.uint64 "$s" r; assert_eq "$u" "$r" "$u"
    done
}
test_errors() {
    for v in 9223372036854775808 -9223372036854775809 '' x 1.5; do assert_rc 1 "math.uint64 '$v' r" "[$v]"; done
    assert_rc 2 'math.uint64'; assert_rc 2 'math.uint64 1 "bad name"'
}
test_print() { assert_out 18446744073709551615 'math.uint64 -1'; }
test_perf() { assert_perf 500 200 'math.uint64 -1 r'; }
