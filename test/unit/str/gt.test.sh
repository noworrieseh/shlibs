# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.gt

test_byte_order() { assert_ok "str.gt b a"; assert_fails "str.gt a b"; assert_fails "str.gt a a"; assert_ok "str.gt a B"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.gt a"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=10000 _n=20 ;;   # str.lt runs expr: about 2 ms
        *) _budget=100 _n=500 ;;   # about 18 us
    esac
    assert_perf "$_budget" "$_n" "str.gt banana apple"
}
