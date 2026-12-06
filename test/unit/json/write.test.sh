# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json

setup() { json.parse D '{"a":[1,2],"b":"é"}'; }
teardown() { json.free D 2>/dev/null; }

test_writes_a_file_with_a_newline() {
    json.write D out.json
    printf '%s\n' '{"a":[1,2],"b":"é"}' > expected
    assert_ok 'cmp -s expected out.json'
}

test_pretty() {
    json.write -p D out.json
    assert_eq '{
  "a": [
    1,
    2
  ],
  "b": "é"
}' "$(cat out.json)"
}

test_stdout() { assert_out '{"a":[1,2],"b":"é"}' 'json.write D -'; }

test_round_trip_through_a_file() {
    json.write --tab D out.json
    json.read E out.json
    assert_out '{"a":[1,2],"b":"é"}' 'json.dump E'
    json.free E
}

test_a_file_that_cannot_be_written() {
    run 'json.write D nodir/out.json'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "cannot write nodir/out.json"
}

test_bad_arguments() {
    assert_rc 2 'json.write D'
    assert_rc 2 'json.write --nope D out.json'
    assert_rc 2 'json.write NotADoc out.json'
}

test_perf() {
    assert_perf 2500 20 'json.write D p.json'      # 0.5-0.8 ms
}
