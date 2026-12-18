# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/http/requests/_canned.sh"

test_save_keeps_every_byte() {
    canned 200 OK
    printf 'a\000b\n\n' >canned.body
    net.http.requests.save r out; assert_eq 0 $?
    assert_ok 'cmp -s canned.body out'
}
test_no_body() { canned 200 OK; rm canned.body; assert_rc 1 'net.http.requests.save r out'; }
test_unwritable() { canned 200 OK x; assert_rc 1 'net.http.requests.save r /nonexistent/dir/f'; }
test_bad_arguments() {
    assert_rc 2 'net.http.requests.save r'
    assert_rc 2 'net.http.requests.save nothing f'
    canned 200 OK; assert_rc 2 "net.http.requests.save r ''"
}

test_perf() {
    canned 200 OK hello
    case $TEST_SHELL in dash|ksh) _budget=10000 ;; *) _budget=1000 ;; esac   # dash, ksh: cmd.cat runs cat
    assert_perf "$_budget" 50 'net.http.requests.save r out'
}
