# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.url.pairs
# import: data.map
# import: data.array

test_map_encoded() {
    data.map.global M; data.map.set M name 'A B'; data.map.set M x '&'
    net.http.url.pairs -e M '&' v; assert_eq 0 $?
    case $v in 'name=A%20B&x=%26'|'x=%26&name=A%20B') ;; *) fail "got $v" ;; esac
    net.http.url.pairs M '; ' v
    case $v in 'name=A B; x=&'|'x=&; name=A B') ;; *) fail "not encoded: $v" ;; esac
}
test_map_keys_are_intact() {
    data.map.global M
    data.array.local K
    local i=0 n k nl='
'
    data.array.fill K 'a b' 'x*' '$(touch injected)' "line${nl}break"
    data.array.length K n
    while [ "$i" -lt "$n" ]; do
        data.array.get K "$i" k
        data.map.set M "$k" "v$i"
        i=$((i + 1))
    done
    net.http.url.pairs -e M '&' v
    assert_no_file injected
    assert_contains "$v" 'a%20b=v0'
    assert_contains "$v" 'x%2A=v1'
    assert_contains "$v" '%24%28touch%20injected%29=v2'
    assert_contains "$v" "line%0Abreak=v3"
}
test_text_as_it_is() { net.http.url.pairs -e 'a=1&b=%20' '&' v; assert_eq 'a=1&b=%20' "$v"; }
test_bad() { assert_rc 2 'net.http.url.pairs a b'; assert_rc 2 "net.http.url.pairs a b 'bad name'"; }

test_perf() {
    data.map.global M; data.map.set M a 1; data.map.set M b 2
    case $TEST_SHELL in dash) _budget=20000 ;; bash3) _budget=6000 ;; *) _budget=1500 ;; esac
    assert_perf "$_budget" 30 "net.http.url.pairs -e M '&' v"
}
