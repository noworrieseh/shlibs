# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float
# import: data.array.get
# import: data.array

test_tobytes32() {
    data.array.global B
    data.float.tobytes 1.5 32 B
    data.array.get B 0 b0; assert_eq 63 "$b0"
    data.array.get B 1 b1; assert_eq 192 "$b1"
    data.array.get B 2 b2; assert_eq 0 "$b2"
    data.array.get B 3 b3; assert_eq 0 "$b3"
}

test_little_endian() {
    data.array.global B
    data.float.tobytes 1.5 32 B le
    data.array.get B 0 b0; assert_eq 0 "$b0"
    data.array.get B 1 b1; assert_eq 0 "$b1"
    data.array.get B 2 b2; assert_eq 192 "$b2"
    data.array.get B 3 b3; assert_eq 63 "$b3"
}

test_tobytes64() {
    data.array.global B
    data.float.tobytes 1.5 64 B
    data.array.get B 0 b0; assert_eq 63 "$b0"
    data.array.get B 1 b1; assert_eq 248 "$b1"
}

test_errors() {
    assert_rc 2 'data.float.tobytes 1 16 B'
    assert_rc 2 'data.float.tobytes 1 32 B xx'
}

test_perf() {
    data.array.global B
    assert_perf 100000 5 'data.float.tobytes 1.5 32 B'
}
