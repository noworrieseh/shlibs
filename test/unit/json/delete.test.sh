# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":1,"b":{"c":[1,2,3]},"d":[0,1,2,3],"e":5}'; }
teardown() { json.free D 2>/dev/null; }

test_a_key_the_others_keep_their_order() {
    json.delete D .b
    assert_out '{"a":1,"d":[0,1,2,3],"e":5}' 'json.dump D'
    json.delete D .a
    json.delete D .e
    assert_out '{"d":[0,1,2,3]}' 'json.dump D'
    json.set D .b 9
    assert_out '{"d":[0,1,2,3],"b":9}' 'json.dump D'
}

test_an_element_the_others_move_down() {
    json.delete D '.d[1]'
    assert_out '[0,2,3]' 'json.dump D .d'
    json.delete D '.d[-1]'
    assert_out '[0,2]' 'json.dump D .d'
    json.delete D '.b.c[0]'
    assert_out '[2,3]' 'json.dump D .b.c'
}

test_missing() {
    assert_rc 1 'json.delete D .x'
    assert_rc 1 'json.delete D ".d[4]"'
}

test_the_root_and_bad_arguments() {
    assert_rc 2 'json.delete D .'
    assert_rc 2 'json.delete D "x"'
    assert_rc 2 'json.delete NotADoc .a'
    assert_rc 2 'json.delete D'
}

test_perf() {
    assert_perf 5000 100 'json.set D .t 1; json.delete D .t'      # 0.6-2.1 ms
}
