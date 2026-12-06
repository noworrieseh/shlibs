# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float
# import: data.bytes.fromhex
# import: data.array.get
# import: data.array

test_frombytes32() {
    data.array.global B
    data.bytes.fromhex 3fc00000 B
    data.float.frombytes B 32 r; assert_eq 1.5 "$r"
}

test_frombytes64() {
    data.array.global B
    data.bytes.fromhex 3ff8000000000000 B
    data.float.frombytes B 64 r; assert_eq 1.5 "$r"
}

test_little_endian() {
    data.array.global B
    data.bytes.fromhex 0000c03f B
    data.float.frombytes B 32 le r; assert_eq 1.5 "$r"
    data.array.get B 0 b0; assert_eq 0 "$b0"
}

test_print() {
    data.array.global B
    data.bytes.fromhex 3fc00000 B
    assert_out 1.5 'data.float.frombytes B 32'
}

test_errors() {
    data.array.global B
    data.bytes.fromhex 3fc000 B
    assert_rc 1 'data.float.frombytes B 32'
    assert_rc 2 'data.float.frombytes B 16'
}

test_perf() {
    data.array.global B
    data.bytes.fromhex 3fc00000 B
    assert_perf 50000 10 'data.float.frombytes B 32 r'
}
