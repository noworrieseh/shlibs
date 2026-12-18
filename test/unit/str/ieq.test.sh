# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.ieq

test_equal_ignoring_case() { assert_ok "str.ieq Hello hELLO"; assert_ok "str.ieq abc abc"; assert_ok "str.ieq '' ''"; }
test_not_equal() { assert_fails "str.ieq abc abd"; assert_fails "str.ieq abc ab"; }
test_no_pattern_matching() { assert_fails "str.ieq 'a*' abc"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.ieq a"; assert_rc 2 "str.ieq a b c"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=1000 _n=500 ;;   # str.lower in shell code (str._case), twice: about 150 us
        *) _budget=250 _n=500 ;;   # about 45 us
    esac
    assert_perf "$_budget" "$_n" "str.ieq Hello hELLO"
    assert_perf 50 500 "str.ieq Hello Hello" "equal strings need no conversion"
}
