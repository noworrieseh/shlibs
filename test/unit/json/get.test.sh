# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"s":"a\"b\nc","n":-1.5e3,"t":true,"z":null,"l":[10,20,{"k":"v"}],"o":{"a.b":1,"":2,"x":{"y":"deep"}}}'; }
teardown() { json.free R 2>/dev/null; json.free Q 2>/dev/null; json.free D 2>/dev/null; unset R Q; }

test_every_value_gives_a_json_var() {
    for p in .s .n .t .z .l .o '.l[2]' '.o.x.y' .; do
        json.get D "$p" R
        assert_eq 0 "$?" "$p"
        assert_empty "$R" "the reference's own value, $p"
    done
    json.get D .s R;      assert_out string 'json.type R .';  assert_out 'a"b
c' 'json.value R'
    json.get D .n R;      assert_out -1.5e3 'json.value R'
    json.get D .z R;      assert_out null 'json.type R .'
    json.get D .l R;      assert_out 3 'json.length R .';     assert_out v "json.value R '[2].k'"
    json.get D .o.x R;    assert_out deep 'json.value R .y'
}

test_paths() {
    json.get D '.l[-1]' R;            assert_out v 'json.value R .k'
    json.get D '.l[01]' R;            assert_out 20 'json.value R'
    json.get D '.o["a.b"]' R;         assert_out 1 'json.value R'
    json.get D '.o.[""]' R;           assert_out 2 'json.value R'
    json.get D '["o"]["x"]["y"]' R;   assert_out deep 'json.value R'
    json.get D '' R;                  assert_out 6 'json.length R .'
}

test_a_reference_shares_its_document() {
    json.get D .l R
    json.set R '[]' 30
    json.set -s R '[2].k' w
    assert_out '[10,20,{"k":"w"},30]' 'json.dump D .l'
    json.set D '.l[0]' 1
    assert_out 1 "json.value R '[0]'"
    json.get R '[2]' Q
    json.set Q .n 1
    assert_out '{"k":"w","n":1}' "json.dump D '.l[2]'"
}

test_a_reference_names_a_slot() {
    json.get D .n R
    json.set R . 7
    assert_out 7 'json.value D .n'
    json.set D .n '"now text"'
    assert_out 'now text' 'json.value R' "it reads what is in the slot now"
    json.get D .o R
    json.set D .o '[1]'
    assert_out array 'json.type R .'
}

test_an_index_reference_follows_the_index() {
    json.get D '.l[1]' R
    json.delete D '.l[0]'
    assert_out v 'json.value R .k'
}

test_the_root() {
    json.get D . R
    json.set R .new 1
    assert_out 1 'json.value D .new'
    json.set R . '"top"'
    assert_out top 'json.value D'
}

test_a_missing_path() {
    R=stale
    assert_rc 1 'json.get D .nope R'
    assert_empty "$R"
    json.get D .l R
    assert_rc 1 'json.get D ".l[9]" R'
    assert_rc 2 'json.type R .' "the old reference is dropped"
    assert_rc 1 'json.get D .s.x R'
    assert_rc 1 'json.get D ".o[0]" R'
    assert_rc 1 'json.get D .z.k R'
}

test_stale_references() {
    json.get D .s R
    json.delete D .s
    run 'json.value R'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "stale reference"
    json.get D '.o.x' R
    json.set D .o 1
    assert_rc 2 'json.length R .' "its parent was replaced"
    json.get D '.l[2]' R
    json.delete D '.l[0]'
    assert_rc 2 'json.type R .' "the index is past the end"
    json.get D . R
    json.free D
    assert_rc 2 'json.type R .' "its document was freed"
    json.free R
    assert_rc 2 'json.free R'
}

test_assigning_over_a_reference_drops_it() {
    json.get D .l R
    json.value D .t R
    assert_eq true "$R"
    assert_rc 2 'json.type R .'
    assert_out '[10,20,{"k":"v"}]' 'json.dump D .l' "what it pointed to is untouched"
}

test_a_document_is_never_assigned_over() {
    json.parse Q '[1]'
    assert_rc 2 'json.get D .t Q'
    assert_out '[1]' 'json.dump Q'
    assert_rc 2 'json.get D .l D'
}

test_without_outvar_it_is_printed() {
    assert_out '"a\"b\nc"' 'json.get D .s'
    assert_out '-1.5e3' 'json.get D .n'
    assert_out null 'json.get D .z'
    assert_out '{"y":"deep"}' 'json.get D .o.x'
    assert_out '[10,20,{"k":"v"}]' 'json.get D .l'
    json.get D .l R
    assert_out '{"k":"v"}' "json.get R '[2]'"
    assert_rc 1 'json.get D .nope'
}

test_bad_arguments() {
    for p in 'x' '..' '.a.' '.l[x]' '.l[1' '.l[]' '["a"' '["a]' '.l[--1]' '.l[1.5]'; do
        run "json.get D '$p' R"
        assert_eq 2 "$RC" "accepted: $p"
    done
    assert_rc 2 'json.get D .s 1bad'
    assert_rc 2 'json.get NotADoc .s R'
    assert_rc 2 'json.get -j D .s R'
}

test_perf() {
    # 200-400 us: the walk, a few data.map/data.array calls, and four assignments
    assert_perf 1000 200 'json.get D .o.x.y R'
    assert_perf 1000 200 'json.get D ".l[1]" R' 'index'
}
