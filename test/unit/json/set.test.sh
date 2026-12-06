# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":1,"l":[1,2],"s":"str"}'; }
teardown() { json.free D 2>/dev/null; }

test_a_json_value() {
    json.set D .a '{"x":[true,null,"t"]}'
    assert_out '{"a":{"x":[true,null,"t"]},"l":[1,2],"s":"str"}' 'json.dump D'
}

test_a_plain_string() {
    json.set -s D .a 'say "hi"
twice'
    assert_out '"say \"hi\"\ntwice"' 'json.dump D .a'
    json.set --string D .b '{not json}'
    assert_out '{not json}' 'json.value D .b'
}

test_a_new_key_goes_last() {
    json.set D .new 5
    assert_out '{"a":1,"l":[1,2],"s":"str","new":5}' 'json.dump D'
    json.set D .a 7
    assert_out '{"a":7,"l":[1,2],"s":"str","new":5}' 'json.dump D'
}

test_missing_containers_are_made() {
    json.set D '.x.y[1].z' '"v"'
    assert_out '{"y":[null,{"z":"v"}]}' 'json.dump D .x'
    json.new D array
    json.set D '[2][0]' 1
    assert_out '[null,null,[1]]' 'json.dump D'
}

test_a_null_in_the_way_is_replaced() {
    json.set D .a null
    json.set D .a.b 1
    assert_out '{"b":1}' 'json.dump D .a'
}

test_arrays() {
    json.set D '.l[]' 3
    json.set D '.l[-1]' 30
    json.set D '.l[0]' 10
    json.set D '.l[5]' 6
    assert_out '[10,2,30,null,null,6]' 'json.dump D .l'
}

test_odd_keys() {
    json.set D '.["a.b[c]"]' 1
    json.set D '["é\n"]' 2
    assert_out 1 "json.value D '[\"a.b[c]\"]'"
    assert_out 2 "json.value D '[\"é\\n\"]'"
}

test_the_root() {
    json.set D . '[1,2]'
    assert_out '[1,2]' 'json.dump D'
    json.set -s D . text
    assert_out '"text"' 'json.dump D'
}

test_a_replaced_container_is_freed() {
    json.set D .a '{"big":[1,2,3,{"x":1}]}'
    json.set D .a '{"n":2}'
    assert_out '{"a":{"n":2},"l":[1,2],"s":"str"}' 'json.dump D'
    json.set D . 1
    json.free D
    assert_no_vars D__ "a replaced container is left"
}

test_errors_change_nothing() {
    run "json.set D .s.x 1"
    assert_eq 2 "$RC"
    assert_contains "$ERR" ".s.x: a key on a string"
    assert_rc 2 "json.set D '.l.k' 1"
    assert_rc 2 "json.set D '.a[0]' 1"
    assert_rc 2 "json.set D '.l[-3]' 1"
    assert_rc 2 "json.set D '.new[-1]' 1"
    assert_rc 2 "json.set D .a '[1,'"
    assert_rc 2 "json.set D '.b..c' 1"
    assert_rc 2 "json.set D .a"
    assert_rc 2 "json.set NotADoc .a 1"
    assert_out '{"a":1,"l":[1,2],"s":"str"}' 'json.dump D'
}

test_through_a_reference() {
    json.get D .l R
    json.set R '[0]' '{"x":1}'
    json.set R '[0].y' 2
    assert_out '{"a":1,"l":[{"x":1,"y":2},2],"s":"str"}' 'json.dump D'
    json.set R . '[7]'
    assert_out '{"a":1,"l":[7],"s":"str"}' 'json.dump D' "the path . is the reference's slot"
    json.get D .a R
    json.set -s R . one
    assert_out one 'json.value D .a'
    json.free R
}

test_perf() {
    # 260-490 us (zsh .. bash 3.2): the value 5 goes through the parser
    assert_perf 2500 200 'json.set D .o.x 5'
    assert_perf 1000 200 'json.set -s D ".l[1]" str' 'string'      # 270-390 us
}
