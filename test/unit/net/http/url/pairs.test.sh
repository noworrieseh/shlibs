# import: net.http.url.pairs
# import: data.map

test_map_encoded() {
    data.map.global M; data.map.set M name 'A B'; data.map.set M x '&'
    net.http.url.pairs -e M '&' v; assert_eq 0 $?
    case $v in 'name=A%20B&x=%26'|'x=%26&name=A%20B') ;; *) fail "got $v" ;; esac
    net.http.url.pairs M '; ' v
    case $v in 'name=A B; x=&'|'x=&; name=A B') ;; *) fail "not encoded: $v" ;; esac
}
test_text_as_it_is() { net.http.url.pairs -e 'a=1&b=%20' '&' v; assert_eq 'a=1&b=%20' "$v"; }
test_bad() { assert_rc 2 'net.http.url.pairs a b'; assert_rc 2 "net.http.url.pairs a b 'bad name'"; }

test_perf() {
    data.map.global M; data.map.set M a 1; data.map.set M b 2
    case $TEST_SHELL in sh) _budget=20000 ;; bash3) _budget=6000 ;; *) _budget=1500 ;; esac
    assert_perf "$_budget" 30 "net.http.url.pairs -e M '&' v"
}
