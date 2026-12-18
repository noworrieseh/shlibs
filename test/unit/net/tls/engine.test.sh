# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.engine
. "$TEST_ROOT/test/support/certs.sh"

shellable() { net.tls.available; }
test_shell_where_it_can() {
    printf 'x' >ca.pem
    net.tls.engine -C ca.pem e f
    if shellable; then assert_eq shell "$e"; assert_eq ca.pem "$f"; else assert_eq ext "$e"; assert_eq '' "$f"; fi
    net.tls.engine -k e f
    if shellable; then assert_eq shell "$e"; fi; assert_eq '' "$f" "-k: nothing to trust"
}
test_ext_for_a_proxy_or_a_time_limit() {
    net.tls.engine -k -x e; assert_eq ext "$e"
    net.tls.engine -k -t e; assert_eq ext "$e"
}
test_no_bundle() {
    shellable || return 0
    SSL_CERT_FILE=/nonexistent
    # only when this machine has no bundle in the usual places either
    net.tls.cabundle f || { net.tls.engine e; assert_eq ext "$e"; }
    unset SSL_CERT_FILE
}
test_bad() { assert_rc 2 'net.tls.engine'; assert_rc 2 'net.tls.engine -z e'; assert_rc 2 "net.tls.engine 'bad name'"; }

test_perf() {
    case $TEST_SHELL in dash|bash3) _budget=3000 ;; *) _budget=600 ;; esac
    assert_perf "$_budget" 50 'net.tls.engine -k e f'
}
