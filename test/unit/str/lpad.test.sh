# import: str.lpad

test_pads_on_the_left() { assert_out "   ab" "str.lpad ab 5 ' '"; assert_out "00042" "str.lpad 42 5 0"; }
test_empty_char_is_a_space() { str.lpad ab 4 '' v; assert_eq "  ab" "$v"; }
test_long_strings_are_unchanged() { assert_out "abcdef" "str.lpad abcdef 3 ' '"; assert_out "abc" "str.lpad abc 3 x"; }
test_bad_arguments() { assert_rc 2 "str.lpad a 3"; assert_rc 2 "str.lpad a x ' '"; assert_rc 2 "str.lpad a 3 ab"; assert_rc 2 "str.lpad a 3 x 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 60 us
    assert_perf 250 500 "str.lpad 42 8 0 v"
}
