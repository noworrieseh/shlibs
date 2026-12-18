# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"

test_text() {
    canned 200 OK '' 'line 1
line 2
'
    net.http.requests.text r v; assert_eq 0 $?; assert_eq 'line 1
line 2
' "$v"
    assert_out 'line 1
line 2' 'net.http.requests.text r'
}
test_no_body() {
    canned 200 OK; rm canned.body
    v=stale; net.http.requests.text r v; assert_eq 1 $?; assert_empty "$v"
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.text'
    assert_rc 2 'net.http.requests.text nothing'
    canned 200 OK
    assert_rc 2 "net.http.requests.text r 'bad name'"
}

test_perf() {
    canned 200 OK '' hello
    case $TEST_SHELL in dash) _budget=25000 ;; zsh) _budget=1000 ;; *) _budget=2500 ;; esac   # sh: cmd.cat runs cat
    assert_perf "$_budget" 100 'net.http.requests.text r v'
}
