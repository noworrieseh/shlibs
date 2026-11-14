# import: str.isdigit

test_digits() { assert_ok "str.isdigit 0123456789"; }
test_not_digits() { for s in '' -1 1.0 ' 1' a1 ½; do assert_fails "str.isdigit '$s'" "[$s]"; done; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isdigit"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isdigit 12345"; }
