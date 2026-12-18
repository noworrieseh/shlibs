# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.header
# import: data.map

test_set_replace_remove() {
    data.map.global M
    net.http.header.set M 'Accept: */*'; assert_eq 0 $?
    data.map.get M accept v; assert_eq 'Accept: */*' "$v"
    net.http.header.set M 'accept:  text/html '; data.map.get M accept v; assert_eq 'accept: text/html' "$v" "any case replaces"
    net.http.header.set M 'Accept:'; assert_rc 1 'data.map.has M accept' "an empty value removes it"
}
test_bad() {
    data.map.global M
    assert_rc 2 'net.http.header.set M nocolon'
    assert_rc 2 "net.http.header.set M 'Bad Name: x'"
    cr=$(printf '\r'); assert_rc 2 "net.http.header.set M 'X: a$cr'"
}

test_perf() {
    data.map.global M
    case $TEST_SHELL in dash|bash3) _budget=3000 ;; *) _budget=500 ;; esac
    assert_perf "$_budget" 50 "net.http.header.set M 'X-Test: value'"
}
