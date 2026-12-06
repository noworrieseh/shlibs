# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_bits32() {
    data.float.tobits 1.5 32 r; assert_eq 3fc00000 "$r"
    data.float.tobits 0 32 r; assert_eq 00000000 "$r"
    data.float.tobits -0 32 r; assert_eq 80000000 "$r"
    data.float.tobits 1.401298464324817e-45 32 r; assert_eq 00000001 "$r"
    data.float.tobits 3.4028234663852886e38 32 r; assert_eq 7f7fffff "$r"
    data.float.tobits 1e39 32 r; assert_eq 7f800000 "$r"
}

test_bits64() {
    data.float.tobits 1.5 64 r; assert_eq 3ff8000000000000 "$r"
    data.float.tobits 5e-324 64 r; assert_eq 0000000000000001 "$r"
}

test_special() {
    data.float.tobits nan 32 r; assert_eq 7fc00000 "$r"
    data.float.tobits inf 64 r; assert_eq 7ff0000000000000 "$r"
    data.float.tobits -inf 32 r; assert_eq ff800000 "$r"
}

test_errors() {
    assert_rc 2 'data.float.tobits 1'
    assert_rc 2 'data.float.tobits 1 16'
}

test_perf() {
    assert_perf 100000 5 'data.float.tobits 1.5 32 r'
}
