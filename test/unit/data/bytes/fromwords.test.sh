# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.fromwords
# import: data.bytes.tohex
# import: data.array

test_be32() {
    data.array.global O
    data.bytes.fromwords 4 O be 305419896 19088743 0 4294967295
    data.bytes.tohex O v
    assert_eq 123456780123456700000000ffffffff "$v"
}

test_be64() {
    data.array.global O
    data.bytes.fromwords 8 O be 18446744073709551615 9223372036854775808
    data.bytes.tohex O v
    assert_eq ffffffffffffffff8000000000000000 "$v"
}

test_le32() {
    data.array.global O
    data.bytes.fromwords 4 O le 67305985
    data.bytes.tohex O v
    assert_eq 01020304 "$v"
}

test_le64() {
    data.array.global O
    data.bytes.fromwords 8 O le 72623859790382856
    data.bytes.tohex O v
    assert_eq 0807060504030201 "$v"
}

test_default_be() {
    data.array.global O
    data.bytes.fromwords 4 O 305419896
    data.bytes.tohex O v
    assert_eq 12345678 "$v"
}

test_negative32() {
    data.array.global O
    data.bytes.fromwords 4 O -1
    data.bytes.tohex O v
    assert_eq ffffffff "$v"
}

test_empty() {
    data.array.global O
    data.bytes.fromwords 4 O
    data.bytes.tohex O v
    assert_empty "$v"
}

test_bad_arguments() {
    data.array.declare O 7
    assert_rc 2 "data.bytes.fromwords 3 O be 1"
    assert_rc 2 "data.bytes.fromwords 4 O xx 1"
    assert_rc 2 "data.bytes.fromwords 4 'bad name' 1"
    assert_rc 2 "data.bytes.fromwords 4 O abc"
    assert_rc 2 "data.bytes.fromwords 4 O 99999999999999999999"
    data.bytes.tohex O v
    assert_eq 07 "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    case $TEST_SHELL in
        bash) _budget=2500 ;;
        zsh) _budget=2500 ;;
        bash3|dash|ksh) _budget=5000 ;;
    esac
    assert_perf "$_budget" 500 "data.bytes.fromwords 4 O be 305419896 19088743 0 4294967295 1 2 3 4"
}
