# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

test_get() {
    data.map.global J; net.http.cookie.set J a 1
    net.http.cookie.get J a v; assert_eq 0 $?; assert_eq 1 "$v"
    assert_out 1 'net.http.cookie.get J a'
    v=stale; net.http.cookie.get J b v; assert_eq 1 $?; assert_eq '' "$v"
    assert_no_vars __nhcg_it
}
test_bad() { assert_rc 2 'net.http.cookie.get nomap a'; }

test_perf() { data.map.global J; net.http.cookie.set J a 1; net.http.cookie.set J b 2
    case $TEST_SHELL in dash|bash3) _budget=4000 ;; *) _budget=800 ;; esac
    assert_perf "$_budget" 50 'net.http.cookie.get J b v'; }
