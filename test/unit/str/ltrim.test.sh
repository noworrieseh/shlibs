# import: str.ltrim

test_leading_only() { assert_out "a b  " "str.ltrim '   a b  '"; }
test_tabs_and_newlines() { str.ltrim "$(printf '\t\n x')" v; assert_eq x "$v"; }
test_all_white_space() { assert_out "" "str.ltrim '   '"; }
test_bad_output_variable_name() { assert_rc 2 "str.ltrim a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 17 us
    assert_perf 100 500 "str.ltrim '   a b  ' v"
}
