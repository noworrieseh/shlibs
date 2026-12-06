# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.tohex
# import: data.bytes.fromhex
# import: data.array

test_hex() { data.array.declare A 72 105 10 255 0; data.bytes.tohex A v; assert_eq 48690aff00 "$v"; }
test_prints() { data.array.declare A 1 2; assert_out 0102 "data.bytes.tohex A"; }
test_empty() { data.array.declare A; data.bytes.tohex A v; assert_eq '' "$v"; }
test_round_trip() { data.array.global A; data.bytes.fromhex 00017f80feff A; data.bytes.tohex A v; assert_eq 00017f80feff "$v"; }
test_not_bytes() {
    # each value is caught by the check made with the printf (__data_bytes_valid_fmt)
    for v in 256 999 1000 -1 01 00 x '' ' 1' '1 2' '$(x)' '1|2' '1,2' 0x10 +5 99999999999999999999; do
        data.array.undeclare B 2>/dev/null; data.array.declare B 1 "$v"
        assert_rc 2 "data.bytes.tohex B v" "[$v]"
    done
}
test_bad_arguments() { data.array.declare B 300; assert_rc 2 "data.bytes.tohex B"; assert_rc 2 "data.bytes.tohex 'bad name'"; data.array.declare A 1; assert_rc 2 "data.bytes.tohex A 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 16 bytes: about 350-510 us
    data.array.declare A 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16
    assert_perf 2500 500 "data.bytes.tohex A v"
}
