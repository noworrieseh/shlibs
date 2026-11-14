# import: bytes.write
# import: bytes.read
# import: array

test_writes_every_byte() { array.declare A 97 0 98 233 10 0 37 92; bytes.write A out; printf 'a\0b\351\n\0%%\\' >want; assert_ok "cmp -s want out"; }
test_stdout() { array.declare A 104 105; bytes.write A >out; assert_eq hi "$(cat out)"; }
test_round_trip() { head -c 200 /dev/urandom >rnd; bytes.read rnd A; bytes.write A copy; assert_ok "cmp -s rnd copy"; }
test_empty() { array.declare A; bytes.write A out; assert_ok "[ -f out ] && [ ! -s out ]"; }
test_unwritable_file() { array.declare A 1; assert_rc 1 "bytes.write A /nonexistent/dir/f"; }
test_bad_arguments() { array.declare B 256; assert_rc 2 "bytes.write B out"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes: about 290-360 us
    array.declare A 1 2 3 4 5 6 7 8
    assert_perf 2500 200 "bytes.write A out"
}
