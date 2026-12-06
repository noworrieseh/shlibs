# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.write
# import: data.bytes.read
# import: data.array

test_writes_every_byte() { data.array.declare A 97 0 98 233 10 0 37 92; data.bytes.write A out; printf 'a\0b\351\n\0%%\\' >want; assert_ok "cmp -s want out"; }
test_stdout() { data.array.declare A 104 105; data.bytes.write A >out; assert_eq hi "$(cat out)"; }
test_round_trip() { data.array.global A; head -c 200 /dev/urandom >rnd; data.bytes.read rnd A; data.bytes.write A copy; assert_ok "cmp -s rnd copy"; }
test_empty() { data.array.declare A; data.bytes.write A out; assert_ok "[ -f out ] && [ ! -s out ]"; }
test_unwritable_file() { data.array.declare A 1; assert_rc 1 "data.bytes.write A /nonexistent/dir/f"; }
test_not_bytes() {
    # each value is caught by the check made with the printf (__data_bytes_valid_fmt)
    for v in 256 999 1000 -1 01 00 x '' ' 1' '1 2' '$(x)' '1|2' '1,2' 0x10 +5 99999999999999999999; do
        data.array.undeclare B 2>/dev/null; data.array.declare B 1 "$v"
        assert_rc 2 "data.bytes.write B out" "[$v]"
    done
}
test_bad_arguments() { data.array.declare B 256; assert_rc 2 "data.bytes.write B out"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes: about 290-360 us
    data.array.declare A 1 2 3 4 5 6 7 8
    assert_perf 2500 200 "data.bytes.write A out"
}
