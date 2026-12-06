# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"

test_release_removes_the_body_and_map() {
    canned 200 OK '' x
    net.http.requests.release r; assert_eq 0 $?
    assert_fails 'test -e canned.body'
    assert_fails 'data.map.ismap r'
}
test_a_file_given_with_o_stays() {
    canned 200 OK '' x; data.map.set r _tmpbody 0
    net.http.requests.release r
    assert_file canned.body
}
test_bad_arguments() { assert_rc 2 'net.http.requests.release'; assert_rc 2 'net.http.requests.release nothing'; }

test_perf() {
    _budget=25000                                    # rm (a process), and the map made and removed
    assert_perf "$_budget" 20 'canned 200 OK; net.http.requests.release r'
}
