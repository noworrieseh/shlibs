# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math.int64hex

test_values() {
    for p in 0:0 00:0 ff:255 0xFF:255 7fffffff:2147483647 ffffffff:4294967295 100000000:4294967296 \
             7fffffffffffffff:9223372036854775807 '8000000000000000:(-9223372036854775807-1)' \
             8000000000000001:-9223372036854775807 ffffffffffffffff:-1 0000ffffffffffffffff:-1 \
             cbbb9d5dc1059ed8:-3766243637369397544 428a2f98d728ae22:4794697086780616226; do
        math.int64hex "${p%%:*}" r; assert_eq "${p#*:}" "$r" "${p%%:*}"
    done
}
test_reads_back() { math.int64hex 8000000000000000 r; assert_eq 1 $(( $r < 0 && $r - 1 > 0 )); }
test_errors() {
    for v in '' 0x g 1ffffffffffffffff -1 '1 2' 12z; do assert_rc 1 "math.int64hex '$v' r" "[$v]"; done
    r=stale; math.int64hex g r; assert_eq '' "$r" "emptied"
    assert_rc 2 'math.int64hex'; assert_rc 2 'math.int64hex 1 "bad name"'
}
test_print() { assert_out -1 'math.int64hex ffffffffffffffff'; }
test_perf() { assert_perf 500 200 'math.int64hex cbbb9d5dc1059ed8 r'; }
