# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

teardown() { json.free D 2>/dev/null; json.free R 2>/dev/null; unset X R; }

test_documents_and_references() {
    json.parse D '{"a":[1]}'
    assert_ok 'json.isdoc D'
    json.get D .a R
    assert_ok 'json.isdoc R'
    json.get D '.a[0]' R
    assert_ok 'json.isdoc R'
}

test_not_a_document() {
    X='{"a":1}'
    assert_rc 1 'json.isdoc X'
    assert_rc 1 'json.isdoc nothing_here'
    json.parse D '{"a":[1]}'
    json.get D .a R
    json.delete D .a
    assert_rc 1 'json.isdoc R' "a stale reference"
}

test_docvar_is_the_document_it_belongs_to() {
    json.parse D '{"a":[1]}'
    json.isdoc D v; assert_eq D "$v"
    json.get D .a R
    json.isdoc R v; assert_eq D "$v" "a reference: the document it points into"
    assert_rc 2 'json.isdoc D 1bad'
}

test_messages_with_m() {
    run 'json.isdoc -m nothing_here'
    assert_eq 1 "$RC"
    assert_contains "$ERR" 'ERROR '
    assert_contains "$ERR" 'nothing_here is not a json document'
    assert_out 'nothing_here is not a json document' 'json.lasterror'
    run 'json.isdoc -m "{x}"'
    assert_eq 2 "$RC"
    assert_contains "$ERR" 'bad document name: {x}'
    json.parse D '{"a":[1]}'
    json.get D .a R
    json.delete D .a
    run 'json.isdoc -m R'
    assert_eq 1 "$RC"
    assert_contains "$ERR" 'R is a stale reference'
    run 'json.isdoc -m D'
    assert_eq 0 "$RC"
    assert_empty "$ERR"
}

test_messages_follow_shlibs_log() {
    SHLIBS_LOG=off
    run 'json.isdoc -m nothing_here'
    assert_eq 1 "$RC"
    assert_empty "$ERR" "SHLIBS_LOG=off silences it"
    assert_out 'nothing_here is not a json document' 'json.lasterror'
    SHLIBS_LOG=
}

test_prints_nothing_and_bad_names() {
    run 'json.isdoc nothing_here'
    assert_empty "$OUT$ERR"
    assert_rc 2 'json.isdoc "{x}"'
    assert_rc 2 'json.isdoc'
}

test_perf() {
    json.parse D '{"a":1}'
    assert_perf 250 500 'json.isdoc D'
}
