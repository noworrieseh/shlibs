# import: net.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.requests.close S 2>/dev/null; rq_stop; }

test_preset_cookies() {
    data.map.global C; data.map.set C m 2
    net.requests.session S -b 'a=1; b=x y' -b C
    net.requests.cookie S a v; assert_eq 0 $?; assert_eq 1 "$v"
    net.requests.cookie S b v; assert_eq 'x y' "$v"
    net.requests.cookie S m v; assert_eq 2 "$v"
    assert_out 1 'net.requests.cookie S a'
}
test_server_cookies() {
    rq_need && return 0
    net.requests.session S
    net.requests.get -s S "$(rq_u /cookie/set)" r
    net.requests.cookie S sid v; assert_eq abc "$v"
    net.requests.cookie S sec v; assert_eq yes "$v"
    assert_rc 1 'net.requests.cookie S bad'
}
test_missing() { net.requests.session S; v=stale; net.requests.cookie S nope v; assert_eq 1 $?; assert_empty "$v"; }
test_bad_arguments() {
    assert_rc 2 'net.requests.cookie S'
    assert_rc 2 'net.requests.cookie nothing a'
    net.requests.session S
    assert_rc 2 "net.requests.cookie S a 'bad name'"
}

test_perf() {
    net.requests.session S -b 'a=1; b=2; c=3'
    _budget=2500
    assert_perf "$_budget" 50 'net.requests.cookie S c v'
}
