# import: bytes.xor
# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_xor() { array.declare A 1 2 255 0; array.declare B 3 2 15 0; bytes.xor A B C; assert_eq "2|0|240|0|" "$(contents C)"; }
test_twice_gives_the_original() { array.declare A 10 20 30; array.declare K 7 7 7; bytes.xor A K C; bytes.xor C K D; assert_eq "10|20|30|" "$(contents D)"; }
test_output_may_be_an_input() { array.declare A 1 1; array.declare B 1 0; bytes.xor A B A; assert_eq "0|1|" "$(contents A)"; }
test_lengths_must_match() { array.declare A 1 2; array.declare B 1; array.declare C keep; assert_rc 1 "bytes.xor A B C"; assert_rc 1 "bytes.xor B A C"; assert_eq "keep|" "$(contents C)"; }
test_empty() { array.declare A; array.declare B; bytes.xor A B C; array.length C n; assert_eq 0 "$n"; }
test_bad_arguments() { array.declare A 1; array.declare X x; assert_rc 2 "bytes.xor A X C"; assert_rc 2 "bytes.xor A A"; assert_rc 2 "bytes.xor A A 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes each: about 420-740 us
    array.declare A 1 2 3 4 5 6 7 8; array.declare B 8 7 6 5 4 3 2 1
    assert_perf 5000 200 "bytes.xor A B C"
}
