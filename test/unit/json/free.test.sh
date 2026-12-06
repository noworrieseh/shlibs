# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

test_the_document_is_gone() {
    json.parse D '{"a":[1,{"b":2}],"c":{}}'
    json.free D
    assert_rc 2 'json.dump D'
    assert_rc 2 'json.free D'
    json.parse D '[]'
    assert_out '[]' 'json.dump D'
    json.free D
}

test_no_variable_is_left() {
    json.parse D '{"a":[1,{"b":2}],"c":{"d":[[]]}}'
    json.free D
    assert_no_vars D__ "a container variable is left"
}

test_a_reference_goes_alone() {
    json.parse D '{"a":[1,2]}'
    json.get D .a R
    json.free R
    assert_rc 2 'json.type R .'
    assert_out '[1,2]' 'json.dump D .a'
    json.get D .a R
    json.free D
    assert_rc 2 'json.length R .' "stale once its document is freed"
    json.free R
}

test_bad_arguments() {
    assert_rc 2 'json.free NotADoc'
    assert_rc 2 'json.free'
}

test_perf() { assert_perf 10000 50 'json.parse P "{\"a\":[1,{\"b\":2}]}"; json.free P'; }      # 1.4-2.9 ms
