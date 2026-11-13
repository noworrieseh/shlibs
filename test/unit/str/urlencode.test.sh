# import: str.urlencode

test_space_and_reserved_characters() { assert_out "a%20b%26c%3Dd" "str.urlencode 'a b&c=d'"; }
test_unreserved_characters_kept() { assert_out "A-z_0.9~" "str.urlencode 'A-z_0.9~'"; }
test_empty() { assert_out "" "str.urlencode ''"; }

test_utf8_is_encoded_byte_by_byte() { assert_out "%C3%A9" "str.urlencode é"; }
test_empty_string() { assert_out "" "str.urlencode ''"; }
test_the_callers_locale_is_restored() {
    LC_ALL=en_US.UTF-8
    str.urlencode "a b" >/dev/null
    assert_eq "en_US.UTF-8" "$LC_ALL"
}

# ---- performance ------------------------------------------------------------

# Currently forks a $(printf) per escaped byte; the budget allows that. Lower it
# when urlencode stops forking.
test_perf() {
    assert_perf 10000 50 "str.urlencode 'a b&c=d'"
}
