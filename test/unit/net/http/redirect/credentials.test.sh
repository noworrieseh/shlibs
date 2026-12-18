# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.redirect

test_requests_same_host() {
    assert_rc 0 'net.http.redirect.credentials http://h/a https://H:8443/b' "the same host, any scheme and port"
    assert_rc 1 'net.http.redirect.credentials http://h/a http://other/b'
}
test_curl_same_origin() {
    assert_rc 0 'net.http.redirect.credentials -o http://h/a http://h:80/b'
    assert_rc 1 'net.http.redirect.credentials -o http://h/a https://h/b' "another scheme"
    assert_rc 1 'net.http.redirect.credentials -o http://h/a http://h:8080/b' "another port"
}
test_bad() { assert_rc 2 'net.http.redirect.credentials nope http://h/'; }

test_perf() {
    case $TEST_SHELL in bash3) _budget=12000 ;; dash) _budget=60000 ;; *) _budget=3000 ;; esac   # two URLs parsed
    assert_perf "$_budget" 20 'net.http.redirect.credentials http://h/a http://h/b'
}
