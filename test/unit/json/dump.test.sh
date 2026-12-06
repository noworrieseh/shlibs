# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":[1,{"b":null}],"e":{},"ea":[],"s":"x"}'; }
teardown() { json.free D 2>/dev/null; }

test_compact() { assert_out '{"a":[1,{"b":null}],"e":{},"ea":[],"s":"x"}' 'json.dump D'; }

test_pretty() {
    run 'json.dump -p D'
    assert_eq '{
  "a": [
    1,
    {
      "b": null
    }
  ],
  "e": {},
  "ea": [],
  "s": "x"
}' "$OUTL"
}

test_indent_and_tab() {
    run 'json.dump -i 4 D .a'
    assert_eq '[
    1,
    {
        "b": null
    }
]' "$OUTL"
    run "json.dump --indent=1 D '.a[1]'"
    assert_eq '{
 "b": null
}' "$OUTL"
    run "json.dump --tab D '.a[1]'"
    assert_eq '{
	"b": null
}' "$OUTL"
    assert_out '[1,{"b":null}]' 'json.dump -i 0 D .a'
}

test_a_path_and_outvar() {
    json.dump D '.a[1]' v
    assert_eq '{"b":null}' "$v"
    json.dump D .s v
    assert_eq '"x"' "$v"
}

test_strings_are_escaped() {
    json.parse D '["q\"\\/\n\t\r\b\f\u0001\u001f\u007f","é😀"]'
    assert_out '["q\"\\/\n\t\r\b\f\u0001\u001f\u007f","é😀"]' 'json.dump D'
}

test_keys_are_escaped_and_keep_their_order() {
    json.parse D '{"z":1,"a\"b":2,"m":3}'
    assert_out '{"z":1,"a\"b":2,"m":3}' 'json.dump D'
}

test_a_missing_path() {
    v=stale
    assert_rc 1 'json.dump D .nope v'
    assert_empty "$v"
}

test_bad_arguments() {
    assert_rc 2 'json.dump -x D'
    assert_rc 2 'json.dump -i 17 D'
    assert_rc 2 'json.dump -i D'
    assert_rc 2 'json.dump D . 1bad'
    assert_rc 2 'json.dump NotADoc'
    assert_rc 2 'json.dump D bad'
}

test_perf() {
    assert_perf 5000 20 'json.dump D . v'      # 0.9-1.5 ms
}
