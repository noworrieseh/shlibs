# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.header
# import: data.map

test_lines_without_host() {
    data.map.global M
    net.http.header.set M 'Host: h'; net.http.header.set M 'Accept: x'; net.http.header.set M 'X-Y: z'
    net.http.header.lines -x host M v; assert_eq 0 $?
    assert_eq 'Accept: x X-Y: z ' "$(printf '%s' "$v" | LC_ALL=C sort | tr '\n' ' ')"
    net.http.header.lines M v; assert_contains "$v" 'Host: h'
}
test_bad() { assert_rc 2 'net.http.header.lines nomap v'; data.map.global M; assert_rc 2 'net.http.header.lines M'; }

test_perf() {
    data.map.global M; net.http.header.set M 'A: 1'; net.http.header.set M 'B: 2'; net.http.header.set M 'Host: h'
    case $TEST_SHELL in dash|bash3) _budget=4000 ;; *) _budget=600 ;; esac
    assert_perf "$_budget" 50 'net.http.header.lines -x host M v'
}
