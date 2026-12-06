# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"o":{"a":1,"b":2},"a":[1,2,3],"s":"héllo","e":"","z":null,"n":5,"t":true}'; }
teardown() { json.free D 2>/dev/null; }

test_sizes() {
    assert_out 7 'json.length D .'
    assert_out 2 'json.length D .o'
    assert_out 3 'json.length D .a'
    assert_out 0 'json.length D .e'
    assert_out 0 'json.length D .z'
}

test_a_string_counts_characters() {
    LC_ALL=en_US.UTF-8; json.length D .s v; unset LC_ALL
    assert_eq 5 "$v" "length of héllo in a UTF-8 locale"
}

test_no_length() {
    assert_rc 2 'json.length D .n'
    assert_rc 2 'json.length D .t'
    v=stale
    assert_rc 1 'json.length D .x v'
    assert_empty "$v"
}

test_perf() { assert_perf 1000 200 'json.length D .a v'; }      # 140-245 us
