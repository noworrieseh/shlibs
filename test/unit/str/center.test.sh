# import: str.center

test_centres() { assert_out "-ab-" "str.center ab 4 -"; assert_out "-ab--" "str.center ab 5 -" "the odd one on the right"; }
test_long_strings_are_unchanged() { assert_out "abc" "str.center abc 2 -"; }
test_bad_arguments() { assert_rc 2 "str.center a 3"; assert_rc 2 "str.center a 3 ab"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 80 us (two str.repeat calls)
    assert_perf 500 500 "str.center ab 9 - v"
}
