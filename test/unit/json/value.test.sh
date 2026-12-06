# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"s":"a\"b\nc","n":-1.5e3,"t":true,"f":false,"z":null,"l":[10,{"k":"v"}],"o":{"x":1}}'; }
teardown() { json.free R 2>/dev/null; json.free D 2>/dev/null; unset R; }

test_a_string_is_its_text() {
    json.value D .s v
    assert_eq 'a"b
c' "$v"
}

test_scalars() {
    assert_out -1.5e3 'json.value D .n'
    assert_out true 'json.value D .t'
    assert_out false 'json.value D .f'
    assert_out null 'json.value D .z'
    assert_out 10 "json.value D '.l[0]'"
}

test_through_a_reference() {
    json.get D '.l[1].k' R
    assert_out v 'json.value R'
    assert_out v 'json.value R .'
    json.get D .l R
    assert_out v "json.value R '[1].k'"
}

test_the_root() {
    json.parse D '"top"'
    assert_out top 'json.value D'
    assert_out top "json.value D ''"
}

test_an_object_or_array_has_no_text_value() {
    run 'json.value D .o v'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "json.dump for JSON text"
    assert_rc 2 'json.value D .l v'
}

test_without_outvar_an_object_or_array_is_dumped() {
    assert_out '{"x":1}' 'json.value D .o'
    assert_out '[10,{"k":"v"}]' 'json.value D .l'
    json.get D .l R
    assert_out '[10,{"k":"v"}]' 'json.value R'
}

test_a_missing_path() {
    v=stale
    assert_rc 1 'json.value D .nope v'
    assert_empty "$v"
    assert_rc 1 "json.value D '.l[5]'"
    assert_rc 1 'json.value D .s.x'
}

test_outvar_rules() {
    json.get D .o R
    json.value D .n R
    assert_eq -1.5e3 "$R"
    assert_rc 2 'json.type R .' "a reference OUTVAR is dropped"
    json.parse E '[]'
    assert_rc 2 'json.value D .n E' "a document is never assigned over"
    assert_out '[]' 'json.dump E'
    json.free E
}

test_bad_arguments() {
    assert_rc 2 'json.value'
    assert_rc 2 'json.value D .n 1bad'
    assert_rc 2 'json.value NotADoc .n'
    assert_rc 2 'json.value D bad'
}

test_perf() {
    assert_perf 1000 200 'json.value D .o.x v'
}
