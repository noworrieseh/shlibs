# import: net.requests
# import: data.map
. "$TEST_ROOT/test/unit/net/requests/_canned.sh"

test_ok() {
    canned 200 OK; assert_rc 0 'net.requests.ok r'
    canned 302 Found; assert_rc 0 'net.requests.ok r'
    canned 404 'Not Found'; assert_rc 1 'net.requests.ok r'
    canned 500 'Server Error'; assert_rc 1 'net.requests.ok r'
}
test_bad_arguments() { assert_rc 2 'net.requests.ok'; assert_rc 2 'net.requests.ok nothing'; }

test_perf() {
    canned 200 OK
    _budget=1000
    assert_perf "$_budget" 200 'net.requests.ok r'
}
