# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":null,"l":[{"b":false}]}'; }
teardown() { json.free D 2>/dev/null; }

test_found() {
    assert_ok 'json.has D .a'
    assert_ok 'json.has D ".l[0].b"'
    assert_ok 'json.has D .'
}

test_not_found() {
    assert_rc 1 'json.has D .b'
    assert_rc 1 'json.has D ".l[1]"'
    assert_rc 1 'json.has D .a.b'
}

test_bad_arguments() {
    assert_rc 2 'json.has D x'
    assert_rc 2 'json.has NotADoc .a'
    assert_rc 2 'json.has D'
}

test_perf() { assert_perf 1000 200 'json.has D ".l[0].b"'; }      # 190-340 us
