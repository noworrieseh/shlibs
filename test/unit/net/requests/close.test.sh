# import: net.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { rq_stop; }

test_close_ends_the_connections() {
    rq_need && return 0
    net.requests.session S
    net.requests.get -s S "$(rq_u /conns)" r
    net.requests.close S; assert_eq 0 $?
    assert_fails 'data.map.ismap S'
    assert_fails 'data.map.ismap S__ck'
    net.requests.text r v; assert_eq '1
' "$v" "the response stays readable"
    net.requests.session S
    net.requests.get -s S "$(rq_u /conns)" r; net.requests.text r v; assert_eq '2
' "$v"
    net.requests.close S
}
test_not_a_session() {
    assert_rc 2 'net.requests.close'
    assert_rc 2 'net.requests.close NOPE'
    data.map.global M
    assert_rc 2 'net.requests.close M'
}

test_perf() {
    case $TEST_SHELL in sh|bash3) _budget=10000 ;; *) _budget=5000 ;; esac     # sh, bash 3.2: the portable map
    assert_perf "$_budget" 20 'net.requests.session P; net.requests.close P'
}
