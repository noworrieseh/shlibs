# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.header
# import: data.map

test_from_text_and_a_map() {
    data.map.global M; data.map.global S; data.map.set S X-Map yes
    net.http.header.load M 'A: 1
B: 2'; assert_eq 0 $?
    net.http.header.load M S
    data.map.get M a v; assert_eq 'A: 1' "$v"
    data.map.get M x-map v; assert_eq 'X-Map: yes' "$v"
    net.http.header.load M ''; assert_eq 0 $? "nothing"
}
test_bad() { data.map.global M; assert_rc 2 "net.http.header.load M 'no colon'"; }
test_bad_map_source_leaves_no_cursor() {
    data.map.global M; data.map.global S
    local nl='
'
    data.map.set S 'A: 1'
    data.map.set S "bad${nl}name" x
    assert_rc 2 'net.http.header.load M S'
    assert_no_vars __nhhl_it
}

test_perf() {
    data.map.global M
    case $TEST_SHELL in dash|bash3) _budget=6000 ;; *) _budget=1200 ;; esac
    assert_perf "$_budget" 30 "net.http.header.load M 'A: 1
B: 2'"
}
