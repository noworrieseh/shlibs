# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math.int64dle

test_small() {
    assert_ok 'math.int64dle 0 0'
    assert_ok 'math.int64dle 7 9'
    assert_ok 'math.int64dle 9 10'
    assert_fails 'math.int64dle 10 9'
    assert_fails 'math.int64dle 1 0'
}

test_64_bit_edges() {
    assert_ok 'math.int64dle 9223372036854775807 9223372036854775807'
    assert_ok 'math.int64dle 9223372036854775807 18446744073709551615'
    assert_ok 'math.int64dle 18446744073709551615 18446744073709551615'
    assert_fails 'math.int64dle 18446744073709551615 9223372036854775807'
    assert_ok 'math.int64dle 999999999 1000000000'
    assert_fails 'math.int64dle 1000000000 999999999'
}

test_errors() {
    assert_rc 2 'math.int64dle'
    assert_rc 2 'math.int64dle 1'
    assert_rc 2 'math.int64dle 1 2 3'
    assert_rc 2 "math.int64dle 01 2"
    assert_rc 2 "math.int64dle x 2"
    assert_rc 2 "math.int64dle '' 2"
    assert_rc 2 'math.int64dle 123456789012345678901 1'
}

test_perf() {
    assert_perf 250 200 'math.int64dle 18446744073709551614 18446744073709551615'
}
