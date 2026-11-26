# import: net.tls.open
# import: net.tls.close
# import: net.tls.check
# import: data.map
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }
# a full check takes seconds in shell code: bash and zsh only
need() {
    case $TEST_SHELL in bash|zsh) ;; *) skip_on "$TEST_SHELL" "slow here"; return 0 ;; esac
    ka_ready && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0
}

test_checked_then_remembered() {
    need && return 0
    data.map.global C
    net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
    net.tls.check.start C ca.pem; assert_eq 0 $? "$TLS_ERROR"
    data.map.get C chains v; case $v in '|ca.pem|'?*'|') ;; *) fail "the chain is remembered: $v" ;; esac
    net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0
    net.tls.check.start C ca.pem; assert_eq 0 $? "the signature only"
    data.map.get C chains w; assert_eq "$v" "$w" "counted once"
}
test_wrong_ca_is_forgotten() {
    need && return 0
    data.map.global C
    net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost other.pem 0 || { fail "$TLS_ERROR"; return; }
    net.tls.check.start C other.pem; assert_eq 1 $?
    data.map.get C chains v; assert_eq '' "$v" "a chain that failed is not one to skip"
}
test_in_the_background() {
    need && return 0
    data.map.global C
    net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
    net.tls.check.start -b C ca.pem; assert_eq 0 $?
    assert_rc 0 'net.tls.check.pending C'
    net.tls.check.wait C e; assert_eq 0 $? "$e"
    assert_rc 1 'net.tls.check.pending C'
}
test_bad() { assert_rc 2 'net.tls.check.start nomap ca.pem'; assert_rc 2 'net.tls.check.start'; }

test_perf() {
    data.map.global C
    assert_perf 3000 50 'net.tls.check.start nomap x' 'a bad CHECKS'
}
