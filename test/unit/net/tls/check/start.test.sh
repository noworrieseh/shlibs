# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: net.tls.close
# import: net.tls.check
# import: data.map
# import: net.tcp.helper
# import: io.fd
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }
# a full check takes seconds in shell code: bash and zsh only
need() {
    case $TEST_SHELL in bash|zsh) ;; *) skip_on "$TEST_SHELL" "slow here"; return 0 ;; esac
    ka_ready && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0
}

# __net_tls_detach, as a background check runs it: the subshell's copy of the connection is closed, the
# parent's connection (and in sh the helper it runs through) is untouched.  No server or crypto: the
# session is given a stand-in connection, a cat between FIFOs in sh, a plain descriptor elsewhere.
test_detach_closes_only_its_copy() {
    shlibs.import net.tls.session
    if [ "$TEST_SHELL" = dash ]; then
        net.tcp.helper.open "$TEST_DIR/d" _h cat || { fail "no helper"; return; }
        _r=${_h%% *}; _w=${_h#* }; _w=${_w%% *}; _p=${_h#* * }; _p=${_p%% *}
    else
        : >"$TEST_DIR/d.file"
        io.fd.open _r w "$TEST_DIR/d.file"; _w=$_r; _h=$_r; _p=
    fi
    __TLS_S_OPEN=1 __TLS_S_EOF=0 __TLS_S_FD=$_h
    ( __net_tls_detach; if { printf x >&"$_w"; } 2>/dev/null; then echo open; else echo closed; fi ) >out 2>/dev/null
    if [ "$TEST_SHELL" = ksh ]; then
        # ksh93 takes a closed descriptor from 10 up for its own (here the subshell's output), so a write
        # to the number can succeed there: what counts is that nothing reached the connection (the file)
        assert_eq 0 "$(wc -c <"$TEST_DIR/d.file" | tr -d ' ')" "the subshell's copy is closed"
    else
        assert_eq closed "$(cat out)" "the subshell's copy is closed"
    fi
    assert_eq 1 "$__TLS_S_OPEN" "the parent's session is untouched"
    if [ -n "$_p" ]; then
        assert_ok "kill -0 $_p" "the helper still runs"
        printf 'ping\n' >&"$_w"; IFS= read -r _l <&"$_r"
        assert_eq ping "$_l" "the parent's connection still works"
        net.tcp.helper.close -d "$_h"
    else
        assert_ok "printf y >&$_w" "the parent's descriptor still works"
        io.fd.close "$_r"
    fi
    __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD=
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
