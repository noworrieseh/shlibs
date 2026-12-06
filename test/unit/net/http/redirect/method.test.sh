# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.redirect

test_requests_rules() {
    net.http.redirect.method 303 POST m; assert_eq 0 $?; assert_eq GET "$m"
    net.http.redirect.method 303 HEAD m; assert_eq HEAD "$m"
    net.http.redirect.method 302 POST m; assert_eq GET "$m"
    net.http.redirect.method 301 PUT m; assert_eq PUT "$m"
    net.http.redirect.method 307 POST m; assert_eq POST "$m"
}
test_curl_rules() {
    net.http.redirect.method -c 303 POST m; assert_eq POST "$m"
    net.http.redirect.method -c 302 POST m; assert_eq POST "$m"
}
test_not_a_redirect() { m=x; net.http.redirect.method 200 GET m; assert_eq 1 $?; assert_eq '' "$m"; }
test_bad() { assert_rc 2 'net.http.redirect.method 301 GET'; }

test_perf() { assert_perf 300 100 'net.http.redirect.method 303 POST m'; }
