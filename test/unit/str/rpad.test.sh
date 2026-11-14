# import: str.rpad

test_pads_on_the_right() { str.rpad ab 5 ' ' v; assert_eq "ab   " "$v"; assert_out "ab..." "str.rpad ab 5 ."; }
test_long_strings_are_unchanged() { assert_out "abcdef" "str.rpad abcdef 3 ' '"; }
test_bad_arguments() { assert_rc 2 "str.rpad a 3"; assert_rc 2 "str.rpad a 3 ab"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 60 us
    assert_perf 250 500 "str.rpad ab 8 . v"
}
