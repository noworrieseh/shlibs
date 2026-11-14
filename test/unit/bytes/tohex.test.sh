# import: bytes.tohex
# import: bytes.fromhex
# import: array

test_hex() { array.declare A 72 105 10 255 0; bytes.tohex A v; assert_eq 48690aff00 "$v"; }
test_prints() { array.declare A 1 2; assert_out 0102 "bytes.tohex A"; }
test_empty() { array.declare A; bytes.tohex A v; assert_eq '' "$v"; }
test_round_trip() { bytes.fromhex 00017f80feff A; bytes.tohex A v; assert_eq 00017f80feff "$v"; }
test_bad_arguments() { array.declare B 300; assert_rc 2 "bytes.tohex B"; assert_rc 2 "bytes.tohex 'bad name'"; array.declare A 1; assert_rc 2 "bytes.tohex A 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 16 bytes: about 350-510 us
    array.declare A 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16
    assert_perf 2500 500 "bytes.tohex A v"
}
