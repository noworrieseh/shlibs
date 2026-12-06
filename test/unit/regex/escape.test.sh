# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: regex.escape
# import: regex.match

test_escaped_text_matches_itself_only() {
    for s in 'a.b' '1+1=2' '(x)' '[y]' 'a|b' '^$' 'c*' 'q?' '{3}' 'back\slash'; do
        regex.escape "$s" re
        assert_ok "regex.match \"\$s\" \"^\$re\\\$\"" "$s"
    done
    regex.escape 'a.b' re
    assert_fails "regex.match axb \"\$re\""
}

test_plain_text_unchanged() {
    regex.escape 'abc DEF 123' re
    assert_eq 'abc DEF 123' "$re"
}

test_bad_outvar() {
    assert_rc 2 "regex.escape x 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 200 'regex.escape "a.b*c" v'
}
