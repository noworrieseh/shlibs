# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"

test_success() { canned 204 'No Content'; assert_rc 0 'net.http.requests.raiseforstatus r'; }
test_client_and_server_errors() {
    canned 404 'Not Found'
    net.http.requests.raiseforstatus r; assert_eq 1 $?
    data.map.get r error v; assert_eq '404 Client Error: Not Found for url: http://example.test/x' "$v"
    data.map.get r error_type v; assert_eq HTTPError "$v"
    canned 503 'Service Unavailable'
    net.http.requests.raiseforstatus r
    data.map.get r error v; assert_eq '503 Server Error: Service Unavailable for url: http://example.test/x' "$v"
}
test_failed_request() {
    canned 200 OK; data.map.set r status_code ''
    assert_rc 1 'net.http.requests.raiseforstatus r'
}
test_bad_arguments() { assert_rc 2 'net.http.requests.raiseforstatus'; assert_rc 2 'net.http.requests.raiseforstatus nothing'; }

test_perf() {
    canned 200 OK
    _budget=1000
    assert_perf "$_budget" 200 'net.http.requests.raiseforstatus r'
}
