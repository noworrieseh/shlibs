# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
# import: json
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"

teardown() { json.free D 2>/dev/null; unset D; }

test_an_object() {
    canned 200 OK 'Content-Type: application/json' '{"name":"shlibs","tags":["a","b"],"n":{"x":1.5}}'
    net.http.requests.json r D
    assert_eq 0 $?
    assert_out shlibs 'json.value D .name'
    assert_out b "json.value D '.tags[1]'"
    assert_out 1.5 'json.value D .n.x'
}

test_any_value_and_white_space() {
    canned 200 OK '' ' [1, "two", null]
'
    net.http.requests.json r D
    assert_out '[1,"two",null]' 'json.dump D'
    canned 200 OK '' '"just text"'
    net.http.requests.json r D
    assert_out 'just text' 'json.value D'
}

test_a_document_is_replaced() {
    json.parse D '{"old":1}'
    canned 200 OK '' '{"new":2}'
    net.http.requests.json r D
    assert_out '{"new":2}' 'json.dump D'
}

test_not_json_is_a_decode_error() {
    canned 200 OK '' '<html>nope</html>'
    run 'net.http.requests.json r D'
    assert_eq 2 "$RC"
    assert_contains "$ERR" 'ERROR ' "logged by json.read (log.error)"
    data.map.get r error_type v; assert_eq JSONDecodeError "$v"
    data.map.get r error v; assert_contains "$v" 'expected a value'
    assert_rc 1 'json.isdoc D' "no document is made"
}

test_the_log_line_follows_shlibs_log() {
    canned 200 OK '' '<html>nope</html>'
    SHLIBS_LOG=off
    run 'net.http.requests.json r D'
    SHLIBS_LOG=
    assert_eq 2 "$RC"
    assert_empty "$ERR"
    data.map.get r error v; assert_contains "$v" 'expected a value' "the response still has the reason"
}

test_an_empty_body_is_a_decode_error() {
    canned 204 'No Content'
    assert_rc 2 'net.http.requests.json r D'
    data.map.get r error_type v; assert_eq JSONDecodeError "$v"
}

test_a_failed_parse_leaves_the_document() {
    json.parse D '[1]'
    canned 200 OK '' '{"a":'
    assert_rc 2 'net.http.requests.json r D'
    assert_out '[1]' 'json.dump D'
}

test_no_body() {
    canned 200 OK; rm canned.body
    assert_rc 1 'net.http.requests.json r D'
}

test_bad_arguments() {
    assert_rc 2 'net.http.requests.json'
    assert_rc 2 'net.http.requests.json nothing D'
    canned 200 OK '' '{}'
    assert_rc 2 "net.http.requests.json r 'bad name'"
    X=taken
    assert_rc 2 'net.http.requests.json r X'
    assert_eq taken "$X"
}

test_perf() {
    canned 200 OK '' '{"name":"shlibs","tags":["a","b"],"ok":true}'
    case $TEST_SHELL in dash) _budget=25000 ;; *) _budget=10000 ;; esac   # json.read: about 2 ms, dash reads the file with a loop
    assert_perf "$_budget" 20 'net.http.requests.json r D'
}
