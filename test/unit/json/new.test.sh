# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

teardown() { json.free D 2>/dev/null; unset X; }

test_an_object_by_default() {
    json.new D
    assert_out '{}' 'json.dump D'
    assert_out object 'json.type D .'
}

test_an_array() {
    json.new D array
    assert_out '[]' 'json.dump D'
}

test_a_document_is_emptied() {
    json.parse D '{"a":[1,{"b":2}]}'
    json.new D
    assert_out '{}' 'json.dump D'
    assert_rc 1 'json.has D .a'
}

test_another_variable_is_refused() {
    X=1
    run 'json.new X'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "already a variable"
    assert_eq 1 "$X"
}

test_an_empty_local_can_be_used() {
    __t_newlocal() { local L; json.new L && json.dump L && json.free L; }
    assert_out '{}' '__t_newlocal'
}

test_bad_arguments() {
    assert_rc 2 'json.new D list'
    assert_rc 2 'json.new 1bad'
    assert_rc 2 'json.new'
    assert_rc 2 'json.new D object x'
}

test_perf() {
    assert_perf 1000 100 'json.new P'      # 220-300 us (bash 5 .. sh)
    json.free P
}
