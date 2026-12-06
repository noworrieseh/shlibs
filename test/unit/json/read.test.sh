# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

teardown() { json.free D 2>/dev/null; }

test_reads_a_file() {
    printf '{"a": [1, 2],\n "b": "c"}\n' > f.json
    json.read D f.json
    assert_out '{"a":[1,2],"b":"c"}' 'json.dump D'
}

test_reads_stdin() {
    json.read D - <<'JSON'
[true, null]
JSON
    assert_out '[true,null]' 'json.dump D'
}

test_a_missing_file() {
    run 'json.read D nothere.json'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "cannot read nothere.json"
}

test_invalid_json() {
    printf '{"a":}' > bad.json
    run 'json.read D bad.json'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "invalid JSON"
}

test_perf() {
    printf '{"name":"shlibs","list":[1,2,3],"o":{"k":"v"}}\n' > p.json
    assert_perf 10000 20 'json.read D p.json'      # 2.0-2.7 ms
}
