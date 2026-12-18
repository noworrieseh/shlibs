# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.header
# import: data.map

test_copy() {
    data.map.global S; data.map.global D
    net.http.header.set S 'A: 1'; net.http.header.set D 'B: 2'; net.http.header.set D 'a: old'
    net.http.header.copy S D; assert_eq 0 $?
    data.map.get D a v; assert_eq 'A: 1' "$v"
    data.map.get D b v; assert_eq 'B: 2' "$v"
}
test_copy_keeps_hostile_names() {
    data.map.global S; data.map.global D
    local nl='
' k
    data.map.set S 'x y*' 'A: 1'
    data.map.set S '$(touch injected)' 'B: 2'
    k="a${nl}b"
    data.map.set S "$k" 'C: 3'
    net.http.header.copy S D; assert_eq 0 $?
    data.map.get D 'x y*' v; assert_eq 'A: 1' "$v"
    data.map.get D '$(touch injected)' v; assert_eq 'B: 2' "$v"
    data.map.get D "$k" v; assert_eq 'C: 3' "$v"
    assert_no_file injected
}
test_bad() { assert_rc 2 'net.http.header.copy nomap D'; }

test_perf() {
    data.map.global S; data.map.global D; net.http.header.set S 'A: 1'; net.http.header.set S 'B: 2'
    case $TEST_SHELL in dash|bash3) _budget=6000 ;; *) _budget=800 ;; esac
    assert_perf "$_budget" 30 'net.http.header.copy S D'
}
