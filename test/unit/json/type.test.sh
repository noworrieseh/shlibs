# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"o":{},"a":[],"s":"","n":0,"t":true,"f":false,"z":null}'; }
teardown() { json.free D 2>/dev/null; }

test_every_type() {
    assert_out object 'json.type D .'
    assert_out object 'json.type D .o'
    assert_out array 'json.type D .a'
    assert_out string 'json.type D .s'
    assert_out number 'json.type D .n'
    assert_out boolean 'json.type D .t'
    assert_out boolean 'json.type D .f'
    assert_out null 'json.type D .z'
}

test_missing_and_bad() {
    v=stale
    assert_rc 1 'json.type D .x v'
    assert_empty "$v"
    assert_rc 2 'json.type D .o 1bad'
    assert_rc 2 'json.type NotADoc .'
}

test_perf() { assert_perf 1000 200 'json.type D .z v'; }      # 110-190 us
