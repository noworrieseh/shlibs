# import: net.http.header
# import: data.map

test_copy() {
    data.map.global S; data.map.global D
    net.http.header.set S 'A: 1'; net.http.header.set D 'B: 2'; net.http.header.set D 'a: old'
    net.http.header.copy S D; assert_eq 0 $?
    data.map.get D a v; assert_eq 'A: 1' "$v"
    data.map.get D b v; assert_eq 'B: 2' "$v"
}
test_bad() { assert_rc 2 'net.http.header.copy nomap D'; }

test_perf() {
    data.map.global S; data.map.global D; net.http.header.set S 'A: 1'; net.http.header.set S 'B: 2'
    case $TEST_SHELL in sh|bash3) _budget=6000 ;; *) _budget=800 ;; esac
    assert_perf "$_budget" 30 'net.http.header.copy S D'
}
