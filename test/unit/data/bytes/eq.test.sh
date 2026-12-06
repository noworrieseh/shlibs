# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.eq
# import: data.array

test_equal() { data.array.declare A 1 2 3; data.array.declare B 1 2 3; assert_ok "data.bytes.eq A B"; }
test_not_equal() { data.array.declare A 1 2 3; data.array.declare B 1 2 4; data.array.declare C 1 2; assert_fails "data.bytes.eq A B"; assert_fails "data.bytes.eq A C"; }
test_empty() { data.array.declare A; data.array.declare B; assert_ok "data.bytes.eq A B"; }
test_bad_arguments() { data.array.declare A 1; data.array.declare X 1000; assert_rc 2 "data.bytes.eq A X"; assert_rc 2 "data.bytes.eq A"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # 8 bytes each: about 400-590 us
    data.array.declare A 1 2 3 4 5 6 7 8; data.array.declare B 1 2 3 4 5 6 7 9
    assert_perf 2500 200 "data.bytes.eq A B"
}
