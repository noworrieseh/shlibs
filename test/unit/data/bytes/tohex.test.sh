# import: data.bytes.tohex
# import: data.bytes.fromhex
# import: data.array

test_hex() { data.array.declare A 72 105 10 255 0; data.bytes.tohex A v; assert_eq 48690aff00 "$v"; }
test_prints() { data.array.declare A 1 2; assert_out 0102 "data.bytes.tohex A"; }
test_empty() { data.array.declare A; data.bytes.tohex A v; assert_eq '' "$v"; }
test_round_trip() { data.bytes.fromhex 00017f80feff A; data.bytes.tohex A v; assert_eq 00017f80feff "$v"; }
test_bad_arguments() { data.array.declare B 300; assert_rc 2 "data.bytes.tohex B"; assert_rc 2 "data.bytes.tohex 'bad name'"; data.array.declare A 1; assert_rc 2 "data.bytes.tohex A 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 16 bytes: about 350-510 us
    data.array.declare A 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16
    assert_perf 2500 500 "data.bytes.tohex A v"
}
