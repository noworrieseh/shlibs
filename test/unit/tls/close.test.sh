# import: tls.open
# import: tls.close
# import: tls.isopen
# import: tls.exchange
. "$TEST_ROOT/test/unit/tls/_helpers.sh"

teardown() { tls.close; servers_stop; }

test_nothing_open() { assert_rc 0 'tls.close'; assert_rc 0 'tls.close'; }
test_close() {
    only_bash || return 0
    ka_ready || { skip_on bash "openssl and python3 are needed for the test server" && return 0; }
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
    tls.close; assert_eq 0 $?
    assert_fails 'tls.isopen'
    rq GET /; assert_rc 1 'tls.exchange req resp'
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'tls.close'; }
