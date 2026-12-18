# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.escape
# import: str.match
# import: str.replace
# import: str.lstrip
# import: str.stripall

test_escapes_glob_characters() {
    str.escape 'a*b?c[d]e\f' v
    assert_eq 'a\*b\?c\[d\]e\\f' "$v"
    str.escape '(x|y)<1-2>^#~!' v
    if [ "$TEST_SHELL" = dash ]; then
        # dash keeps the backslash before ^ in a pattern from a variable, so escape.sh leaves ^ alone.
        assert_eq '\(x\|y\)\<1-2\>^\#\~\!' "$v"
    else
        assert_eq '\(x\|y\)\<1-2\>\^\#\~\!' "$v"
    fi
}
test_plain_text_unchanged() { assert_out "abc-def 1" "str.escape 'abc-def 1'"; assert_out "" "str.escape ''"; }
test_the_result_matches_literally() {
    for s in 'a*b' '[x]' '?' 'a\b' '(a|b)' '<1-3>' '#x' '^x' 'x~y' '!x' '*'; do
        str.escape "$s" p
        assert_ok "str.match '$s' \"\$p\"" "match [$s]"
        assert_fails "str.match 'zz$s' \"\$p\"" "only [$s]"
        V="1${s}2"; str.replace V "$p" -; assert_eq 1-2 "$V" "replace [$s]"
    done
    str.escape '*' p; str.lstrip '**a' "$p" v; assert_eq '*a' "$v" "lstrip removes one"
    str.escape '.' p; str.stripall 'a.b.c' "$p" v; assert_eq abc "$v"
}
test_bad_output_variable_name() { assert_rc 2 "str.escape a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 45 us
    assert_perf 250 500 "str.escape 'file[1]*.txt' v"
}
