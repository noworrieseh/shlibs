# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json
# import: data.array

setup() { json.parse D '{"z":1,"a b":2,"multi\nline":3,"o":{},"l":["x","y"]}'; }
teardown() { data.array.isarray K || data.array.global K; json.free D 2>/dev/null; data.array.undeclare K 2>/dev/null; }

test_into_an_array_in_order() {
    data.array.global K
    json.keys D . K
    data.array.length K n; assert_eq 5 "$n"
    data.array.get K 0 v; assert_eq z "$v"
    data.array.get K 1 v; assert_eq 'a b' "$v"
    data.array.get K 2 v; assert_eq 'multi
line' "$v"
    data.array.get K 4 v; assert_eq l "$v"
}

test_printed() {
    run 'json.keys D .l'
    assert_eq '0
1' "$OUTL"
    run 'json.keys D .o'
    assert_empty "$OUT"
}

test_an_array_gives_its_indexes() {
    data.array.global K
    json.keys D .l K
    data.array.join K , v
    assert_eq 0,1 "$v"
    json.keys D .o K
    data.array.length K n; assert_eq 0 "$n"
}

test_errors() {
    assert_rc 1 'json.keys D .x'
    run 'json.keys D .z'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not an object or array"
    assert_rc 2 'json.keys D . 1bad'
    assert_rc 2 'json.keys NotADoc .'
}

test_perf() { data.array.global K; assert_perf 1000 200 'json.keys D . K'; }      # 150-310 us
