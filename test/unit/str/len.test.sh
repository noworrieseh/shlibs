# import: str.len

test_length() { assert_out 5 "str.len hello"; assert_out 0 "str.len ''"; }
test_white_space_and_newlines_count() { str.len " a
b " v; assert_eq 5 "$v"; }
test_output_variable() { str.len hello v; assert_eq 5 "$v"; }
test_characters_in_a_utf8_locale() {
    LC_ALL=en_US.UTF-8; str.len 'é€' v; unset LC_ALL
    assert_eq 2 "$v"
}
test_bad_output_variable_name() { assert_rc 2 "str.len a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 15 us
    assert_perf 100 500 "str.len hello v"
}
