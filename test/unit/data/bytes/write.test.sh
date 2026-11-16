# import: data.bytes.write
# import: data.bytes.read
# import: data.array

test_writes_every_byte() { data.array.declare A 97 0 98 233 10 0 37 92; data.bytes.write A out; printf 'a\0b\351\n\0%%\\' >want; assert_ok "cmp -s want out"; }
test_stdout() { data.array.declare A 104 105; data.bytes.write A >out; assert_eq hi "$(cat out)"; }
test_round_trip() { head -c 200 /dev/urandom >rnd; data.bytes.read rnd A; data.bytes.write A copy; assert_ok "cmp -s rnd copy"; }
test_empty() { data.array.declare A; data.bytes.write A out; assert_ok "[ -f out ] && [ ! -s out ]"; }
test_unwritable_file() { data.array.declare A 1; assert_rc 1 "data.bytes.write A /nonexistent/dir/f"; }
test_bad_arguments() { data.array.declare B 256; assert_rc 2 "data.bytes.write B out"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes: about 290-360 us
    data.array.declare A 1 2 3 4 5 6 7 8
    assert_perf 2500 200 "data.bytes.write A out"
}
