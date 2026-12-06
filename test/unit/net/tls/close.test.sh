# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: net.tls.close
# import: net.tls.isopen
# import: net.tls.exchange
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }

test_nothing_open() { assert_rc 0 'net.tls.close'; assert_rc 0 'net.tls.close'; }
test_close() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
net.tls.close; assert_eq 0 $?
assert_fails 'net.tls.isopen'
rq GET /; assert_rc 1 'net.tls.exchange req resp'
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 'net.tls.close'; }
