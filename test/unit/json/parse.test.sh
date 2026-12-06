# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

teardown() { json.free D 2>/dev/null; json.free E 2>/dev/null; unset X; }

test_nested_values_round_trip() {
    json.parse D '{"a":[1,2.5,-3e+2,{"x":null,"y":true,"z":false}],"s":"t","e":{},"ea":[]}'
    assert_out '{"a":[1,2.5,-3e+2,{"x":null,"y":true,"z":false}],"s":"t","e":{},"ea":[]}' 'json.dump D'
}

test_any_value_can_be_the_root() {
    json.parse D 42;        assert_out 42 'json.value D .'
    json.parse D '"txt"';   assert_out txt 'json.value D .'
    json.parse D ' true ';  assert_out boolean 'json.type D .'
    json.parse D null;      assert_out null 'json.type D .'
}

test_white_space_anywhere() {
    nl='
'
    json.parse D " $nl {  \"a\" : [ 1 ,$nl	2 ] ,\"b\":{ } }$nl "
    assert_out '{"a":[1,2],"b":{}}' 'json.dump D'
}

test_string_escapes_are_decoded() {
    json.parse D '["q\"b\\s\/n\nt\tr\rbs\bff\f","\u00e9\u20ac","\ud83d\ude00","\ud800x"]'
    json.value D '[0]' v
    assert_eq "q\"b\\s/n
t	r$(printf '\r')bs$(printf '\b')ff$(printf '\f')" "$v"
    json.value D '[1]' v; assert_eq 'é€' "$v"
    json.value D '[2]' v; assert_eq '😀' "$v"
    json.value D '[3]' v; assert_eq '�x' "$v" "a lone surrogate is U+FFFD"
}

test_utf8_passes_through() {
    json.parse D '{"clé":"→ ünïcödé 😀"}'
    assert_out '→ ünïcödé 😀' "json.value D '.clé'"
}

test_numbers_are_kept_as_written() {
    json.parse D '[1.50,-0,1E+2,0.0e-0,12345678901234567890]'
    assert_out '[1.50,-0,1E+2,0.0e-0,12345678901234567890]' 'json.dump D'
}

test_a_repeated_key_keeps_its_place_and_the_last_value() {
    json.parse D '{"a":1,"b":2,"a":{"c":3}}'
    assert_out '{"a":{"c":3},"b":2}' 'json.dump D'
}

test_invalid_json_is_refused() {
    for t in '' '[' '{"a":1,}' '[1,]' '01' '1.' '.5' '-' '1e' '+1' '"a' '"\x"' '"\u12"' 'tru' \
            '[1 2]' '{"a" 1}' '{1:2}' '"a	b"' '[}' '{]' '1 2' '{"a":}' '[,1]' '"\u0000"' '[1,,2]' \
            '0x1' '[1]]' 'nan' 'True' "'a'"; do
        run "json.parse D '$t'"
        assert_eq 2 "$RC" "accepted: $t"
    done
    assert_rc 2 'json.has D .' "a failed parse makes no document"
}

test_the_message_says_what_and_where() {
    run "json.parse D '{\"a\":[1,2 3]}'"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "invalid JSON: expected ',' or a closing bracket at: 3]}"
}

test_a_failed_parse_leaves_the_document_as_it_was() {
    json.parse D '{"keep":[1,2]}'
    assert_rc 2 "json.parse D '{\"a\":[1,{\"b\":'"
    assert_out '{"keep":[1,2]}' 'json.dump D'
}

test_text_is_never_run() {
    json.parse D '{"$(touch x1)":"`touch x2`","a;touch x3":"${x4:=y}"}'
    assert_no_file x1
    assert_no_file x2
    assert_no_file x3
    assert_out '`touch x2`' "json.value D '[\"\$(touch x1)\"]'"
    assert_out '${x4:=y}' "json.value D '[\"a;touch x3\"]'"
}

test_long_text_crosses_the_window() {
    # strings, numbers and arrays longer than the parser's window
    s=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
    s=$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s$s
    n=1234567890123456789012345678901234567890; n=$n$n$n$n$n$n$n$n$n$n$n$n$n$n$n$n$n$n
    a='[0'; i=1
    while [ $i -lt 600 ]; do a="$a, $i"; i=$((i + 1)); done
    json.parse D "{\"s\":\"$s\\n\",\"n\":$n,\"a\":$a],\"w\":\"\\u00e9\"}"
    json.value D .s v;   assert_eq "$s
" "$v"
    json.value D .n v;   assert_eq "$n" "$v"
    json.length D .a v; assert_eq 600 "$v"
    json.value D '.a[599]' v; assert_eq 599 "$v"
    json.value D .w v;   assert_eq é "$v"
}

test_a_reference_becomes_a_document_of_its_own() {
    json.parse D '{"a":[1,2]}'
    json.get D .a E
    assert_rc 2 "json.parse E '[1,'"
    assert_out 2 'json.length E .' "still the reference after a failed parse"
    json.parse E '{"x":1}'
    assert_out '{"x":1}' 'json.dump E'
    assert_out '{"a":[1,2]}' 'json.dump D' "the document it pointed into is untouched"
}

test_another_variable_is_refused() {
    X=1
    assert_rc 2 "json.parse X '{}'"
    assert_eq 1 "$X"
    assert_rc 2 "json.parse D"
}

test_perf() {
    # 1.7-2.3 ms (bash 5, zsh, bash 3.2), more in sh
    assert_perf 10000 20 "json.parse E '{\"name\":\"shlibs\",\"tags\":[\"a\",\"b\"],\"n\":1.5,\"ok\":true}'"
}
