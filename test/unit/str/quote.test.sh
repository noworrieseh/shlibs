# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.quote

test_safe_strings_are_unchanged() { assert_out "abc" "str.quote abc"; assert_out "a/b.c:d=e,f@g%h+i-j_k" "str.quote a/b.c:d=e,f@g%h+i-j_k"; }
test_empty_string() { assert_out "''" "str.quote ''"; }
test_anything_else_is_single_quoted() { assert_out "'a b'" "str.quote 'a b'"; assert_out "'\$x'" "str.quote '\$x'"; }
test_single_quotes() { str.quote "it's" v; assert_eq "'it'\\''s'" "$v"; }
test_round_trip_through_eval() {
    for s in "a b" "it's" "''" '$(echo x)' '`x`' '"' '\' 'a
b' '*' '-n' ' ' "'"; do
        str.quote "$s" q
        eval "r=$q"
        assert_eq "$s" "$r" "[$s]"
    done
}
test_bad_output_variable_name() { assert_rc 2 "str.quote a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 25 us
    assert_perf 250 500 'str.quote "it'"'"'s here" v'
}
