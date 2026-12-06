# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.eq_fast
# import: data.array

test_equal() { data.array.declare A 1 2 3; data.array.declare B 1 2 3; assert_ok "data.bytes.eq_fast A B"; }
test_not_equal() {
    data.array.declare A 1 2 3; data.array.declare B 1 2 4; data.array.declare C 1 2
    assert_fails "data.bytes.eq_fast A B"; assert_fails "data.bytes.eq_fast A C"; assert_fails "data.bytes.eq_fast C A"
}
test_empty() { data.array.declare A; data.array.declare B; assert_ok "data.bytes.eq_fast A B"; }
test_every_byte_counts() {
    # a difference in the first or the last byte is found as well as one in the middle
    data.array.declare A 0 255 7 9; data.array.declare B 1 255 7 9; data.array.declare C 0 255 7 8
    assert_fails "data.bytes.eq_fast A B"; assert_fails "data.bytes.eq_fast A C"; assert_ok "data.bytes.eq_fast A A"
}
test_caller_locals() {
    # arrays local to the caller are read (dynamic scope), whatever their names
    f() { local -a x y; data.array.declare x 4 5; data.array.declare y 4 5; data.bytes.eq_fast x y; }
    case $TEST_SHELL in bash|zsh) assert_ok f ;; esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # bash and zsh: no checks, so well below data.bytes.eq; sh runs data.bytes.eq
    data.array.declare A 1 2 3 4 5 6 7 8; data.array.declare B 1 2 3 4 5 6 7 9
    assert_perf 2500 200 "data.bytes.eq_fast A B"
}
