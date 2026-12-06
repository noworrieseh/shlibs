# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: json
# json.lasterror: the message of the last json.* failure

test_the_last_message() {
    json.parse D '[1]'
    json.get D '.[' R 2>/dev/null
    assert_out 'bad path: .[' 'json.lasterror'
    json.parse E '[1,' 2>/dev/null
    json.lasterror m
    assert_contains "$m" 'invalid JSON: '
}

test_kept_until_the_next_failure() {
    json.parse D '{' 2>/dev/null
    json.parse D '{"a":1}'
    json.lasterror m
    assert_contains "$m" 'invalid JSON: ' "a success does not clear it"
}

test_bad_arguments() {
    assert_rc 2 'json.lasterror "{x}"'
    assert_rc 2 'json.lasterror a b'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'json.lasterror m'
}
