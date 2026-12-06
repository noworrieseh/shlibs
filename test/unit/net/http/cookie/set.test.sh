# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.cookie
# import: data.map

test_every_host() {
    data.map.global J
    net.http.cookie.set J a 1; assert_eq 0 $?
    net.http.cookie.header J anything.test /x http v; assert_eq a=1 "$v"
}
test_bad() { assert_rc 2 'net.http.cookie.set nomap a 1'; assert_rc 2 'net.http.cookie.set J a'; }

test_perf() { data.map.global J; assert_perf 600 50 'net.http.cookie.set J a 1'; }
