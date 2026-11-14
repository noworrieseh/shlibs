# import: bytes.eq
# import: array

test_equal() { array.declare A 1 2 3; array.declare B 1 2 3; assert_ok "bytes.eq A B"; }
test_not_equal() { array.declare A 1 2 3; array.declare B 1 2 4; array.declare C 1 2; assert_fails "bytes.eq A B"; assert_fails "bytes.eq A C"; }
test_empty() { array.declare A; array.declare B; assert_ok "bytes.eq A B"; }
test_bad_arguments() { array.declare A 1; array.declare X 1000; assert_rc 2 "bytes.eq A X"; assert_rc 2 "bytes.eq A"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes each: about 400-590 us
    array.declare A 1 2 3 4 5 6 7 8; array.declare B 1 2 3 4 5 6 7 9
    assert_perf 2500 200 "bytes.eq A B"
}
