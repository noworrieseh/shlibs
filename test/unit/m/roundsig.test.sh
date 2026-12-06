# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.roundsig
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.roundsig 123456 2 r; assert_eq '120000' "$r" '123456 2'
}

test_vectors() {
    m_vectors dec.txt m roundsig
}

test_print() {
    assert_out '120000' 'm.roundsig 123456 2'
}

test_errors() {
    assert_rc 2 'm.roundsig'
    assert_rc 2 'm.roundsig 123456 2 r extra arguments'
    assert_rc 2 'm.roundsig 123456 2 1bad'
    r=old; m.roundsig 1 0 r; assert_eq 2 $? '1 0'; assert_empty "$r" "OUTVAR emptied"
}

test_perf() {
    assert_perf 1000 200 'm.roundsig 123456 2 r'
}
