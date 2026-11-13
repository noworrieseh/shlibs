# import: str.urldecode

test_decodes_percent_escapes() { assert_out "a b&c=d" "str.urldecode 'a%20b%26c%3Dd'"; }
test_plus_is_a_space() { assert_out "a b" "str.urldecode 'a+b'"; }
test_plain_text_unchanged() { assert_out "abc" "str.urldecode abc"; }

test_utf8_bytes() { assert_out "é" "str.urldecode %C3%A9"; }
test_a_percent_that_is_not_an_escape_is_kept() { assert_out "100% sure %zz" "str.urldecode '100%+sure+%zz'"; }
test_encoded_percent_and_letters() { assert_out "%A" "str.urldecode %25%41"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 50 "str.urldecode 'a%20b%26c%3Dd'"
}
