# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.squote

test_quotes_everything() {
    assert_out "'abc'" "str.squote abc"
    assert_out "''" "str.squote ''"
    assert_out "'a b'" "str.squote 'a b'"
    assert_out "'a/b.c:d=e,f@g%h+i-j_k'" "str.squote a/b.c:d=e,f@g%h+i-j_k"
}
test_single_quotes() {
    str.squote "it's" v
    assert_eq "'it'\\''s'" "$v"
}
test_round_trip_through_eval() {
    for s in "a b" "it's" "''" '$(echo x)' '`x`' '"' '\' '*' '-n' ' ' "'"; do
        str.squote "$s" q
        eval "r=$q"
        assert_eq "$s" "$r" "[$s]"
    done
}
test_bad_output_variable_name() { assert_rc 2 "str.squote a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 500 "str.squote 'it'\\''s here' v"; }
