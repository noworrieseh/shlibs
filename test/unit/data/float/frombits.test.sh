# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_frombits32() {
    data.float.frombits 3fc00000 32 r; assert_eq 1.5 "$r"
    data.float.frombits 00000000 32 r; assert_eq 0 "$r"
    data.float.frombits 80000000 32 r; assert_eq -0 "$r"
    data.float.frombits bf800000 32 r; assert_eq -1 "$r"
}

test_frombits64() {
    data.float.frombits 3ff8000000000000 64 r; assert_eq 1.5 "$r"
    data.float.frombits 3ff0000000000000 64 r; assert_eq 1 "$r"
}

test_special() {
    data.float.frombits 7f800000 32 r; assert_eq inf "$r"
    data.float.frombits ff800000 32 r; assert_eq -inf "$r"
    data.float.frombits 7fc00000 32 r; assert_eq nan "$r"
}

test_errors() {
    assert_rc 2 'data.float.frombits 3fc00000'
    assert_rc 2 'data.float.frombits xyz 32'
    assert_rc 2 'data.float.frombits 3fc00000 16'
    assert_rc 2 'data.float.frombits 3fc000 32'
}

test_perf() {
    assert_perf 50000 10 'data.float.frombits 3fc00000 32 r'
}
