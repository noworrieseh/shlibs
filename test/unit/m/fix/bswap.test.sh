# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.bswap
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.bswap u32 0x11223344 r; assert_eq '1144201745' "$r" 'u32 0x11223344'
}

test_vectors() {
    m_vectors fix.txt m.fix bswap
}

test_print() {
    assert_out '1144201745' 'm.fix.bswap u32 0x11223344'
}

test_errors() {
    assert_rc 2 'm.fix.bswap'
    assert_rc 2 'm.fix.bswap u32 0x11223344 r extra arguments'
    assert_rc 2 'm.fix.bswap u32 0x11223344 1bad'
    r=old; m.fix.bswap u32 x r; assert_eq 2 $? 'u32 x'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 2500 200 'm.fix.bswap u32 0x11223344 r'
}
