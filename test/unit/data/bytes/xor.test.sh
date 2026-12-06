# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.xor
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_xor() { data.array.global C; data.array.declare A 1 2 255 0; data.array.declare B 3 2 15 0; data.bytes.xor A B C; assert_eq "2|0|240|0|" "$(contents C)"; }
test_twice_gives_the_original() { data.array.local C D; data.array.declare A 10 20 30; data.array.declare K 7 7 7; data.bytes.xor A K C; data.bytes.xor C K D; assert_eq "10|20|30|" "$(contents D)"; }
test_output_may_be_an_input() { data.array.declare A 1 1; data.array.declare B 1 0; data.bytes.xor A B A; assert_eq "0|1|" "$(contents A)"; }
test_lengths_must_match() { data.array.declare A 1 2; data.array.declare B 1; data.array.declare C keep; assert_rc 1 "data.bytes.xor A B C"; assert_rc 1 "data.bytes.xor B A C"; assert_eq "keep|" "$(contents C)"; }
test_empty() { data.array.global C; data.array.declare A; data.array.declare B; data.bytes.xor A B C; data.array.length C n; assert_eq 0 "$n"; }
test_bad_arguments() { data.array.declare A 1; data.array.declare X x; assert_rc 2 "data.bytes.xor A X C"; assert_rc 2 "data.bytes.xor A A"; assert_rc 2 "data.bytes.xor A A 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global C
    # 8 bytes each: about 420-740 us
    data.array.declare A 1 2 3 4 5 6 7 8; data.array.declare B 8 7 6 5 4 3 2 1
    assert_perf 5000 200 "data.bytes.xor A B C"
}
