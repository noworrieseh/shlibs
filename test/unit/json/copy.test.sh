# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":{"b":[1,{"c":"x"}],"e":{}},"s":"t"}'; }
teardown() { json.free R 2>/dev/null; json.free C 2>/dev/null; json.free D 2>/dev/null; unset R X; }

test_a_whole_document() {
    json.copy D C
    assert_out '{"a":{"b":[1,{"c":"x"}],"e":{}},"s":"t"}' 'json.dump C'
}

test_the_copy_is_independent() {
    json.copy D C
    json.set C '.a.b[1].c' '"y"'
    json.delete D .s
    assert_out '{"a":{"b":[1,{"c":"y"}],"e":{}},"s":"t"}' 'json.dump C'
    assert_out '{"a":{"b":[1,{"c":"x"}],"e":{}}}' 'json.dump D'
    json.free D
    assert_out y "json.value C '.a.b[1].c'"
}

test_a_part_through_a_reference() {
    json.get D .a.b R
    json.copy R C
    json.set C '[]' 2
    assert_out '[1,{"c":"x"},2]' 'json.dump C'
    assert_out '[1,{"c":"x"}]' 'json.dump D .a.b'
    json.set C . '"whole"'
    assert_out '"whole"' 'json.dump C' "the copy's root can be replaced"
}

test_a_scalar_root() {
    json.parse D '"just text"'
    json.copy D C
    assert_out 'just text' 'json.value C .'
}

test_onto_a_document_or_reference() {
    json.parse C '[9]'
    json.copy D C
    assert_out t 'json.value C .s'
    json.get D .a R
    json.copy D R
    assert_out t 'json.value R .s'
    json.set R .s 1
    assert_out t 'json.value D .s' "R became a document of its own"
}

test_bad_arguments() {
    X=1
    assert_rc 2 'json.copy D X'
    assert_eq 1 "$X"
    assert_rc 2 'json.copy D D'
    assert_rc 2 'json.copy NotADoc C'
    assert_rc 2 'json.copy D'
    assert_rc 2 'json.copy D 1bad'
}

test_perf() {
    assert_perf 10000 50 'json.copy D C'
}
