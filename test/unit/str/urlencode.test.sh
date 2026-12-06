# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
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

test_every_reserved_ascii_character() {
    assert_out '%20%21%22%23%24%25%26%27%28%29%2A%2B%2C%2F%3A%3B%3C%3D%3E%3F%40%5B%5C%5D%5E%60%7B%7C%7D' \
        "str.urlencode ' !\"#\$%&'\\''()*+,/:;<=>?@[\\]^\`{|}'"
}
test_control_characters() { assert_out "%09%0A" "str.urlencode \"\$(printf '\\t\\nx')\" | sed 's/x\$//'"; }
test_high_bytes() { assert_out "%E2%82%AC" "str.urlencode €"; }
test_output_variable() { str.urlencode 'a b' v; assert_eq a%20b "$v"; }
test_the_callers_unset_locale_stays_unset() {
    unset LC_ALL
    str.urlencode 'a b' v
    assert_eq unset "${LC_ALL-unset}"
}
test_bad_output_variable_name() { assert_rc 2 "str.urlencode a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # no process: about 130 us
    assert_perf 1000 200 "str.urlencode 'a b&c=d' v"
}
