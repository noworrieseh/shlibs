# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.isvalid
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    assert_ok 'm.fix.isvalid i8 -128'
    assert_ok 'm.fix.isvalid u8 255'
    assert_ok 'm.fix.isvalid u8 0xff'
    assert_ok 'm.fix.isvalid i64 -9223372036854775808'
    assert_fails 'm.fix.isvalid i8 128'
    assert_fails 'm.fix.isvalid u8 -1'
    assert_fails 'm.fix.isvalid u8 0x100'
    assert_fails 'm.fix.isvalid i8 1.0'
}

test_vectors() {
    m_vectors fix.txt m.fix isvalid
}

test_errors() {
    assert_rc 2 'm.fix.isvalid'
    assert_rc 2 'm.fix.isvalid i8 -128 x y z'
}

test_perf() {
    assert_perf 500 200 'm.fix.isvalid i8 -128'
}
