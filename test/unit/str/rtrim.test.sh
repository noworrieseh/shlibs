# import: str.rtrim

test_trailing_only() { str.rtrim '   a b  ' v; assert_eq "   a b" "$v"; }
test_tabs_and_newlines() { str.rtrim "x$(printf ' \t\n.')" v; assert_eq "x$(printf ' \t\n.')" "$v" "nothing after the dot"; str.rtrim "x 	
" v; assert_eq x "$v"; }
test_all_white_space() { assert_out "" "str.rtrim '   '"; }
test_bad_output_variable_name() { assert_rc 2 "str.rtrim a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 17 us
    assert_perf 100 500 "str.rtrim '   a b  ' v"
}
