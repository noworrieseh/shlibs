# import: str.isspace

test_white_space() { assert_ok "str.isspace ' '"; assert_ok "str.isspace \"\$(printf ' \\t\\r\\f\\v')\""; assert_ok "str.isspace '
'"; }
test_not() { assert_fails "str.isspace ''"; assert_fails "str.isspace ' a '"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.isspace"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.isspace '   '"; }
