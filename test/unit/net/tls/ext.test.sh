# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.ext
# import: time.now
# import: proc.until
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/support/net.sh"

have_openssl_server() { command -v openssl >/dev/null 2>&1; }
# s_server_port: set port to the one s_server (SPID) listens on; done too when it has exited
s_server_port() {
    port=$(lsof -nP -a -p "$SPID" -iTCP -sTCP:LISTEN -Fn 2>/dev/null | sed -n 's/^n.*:\([0-9][0-9]*\)$/\1/p' | head -n 1)
    [ -n "$port" ] || ! kill -0 "$SPID" 2>/dev/null
}
# _no_client PORT: no s_client connected to 127.0.0.1:PORT is left (a condition for proc.until)
_no_client() { ! ps -ax -o command= | grep -q "[s]_client.*127.0.0.1:$1"; }
setup() {
    have_openssl_server || return 0
    # a config file for the SAN: LibreSSL's req has no -addext
    printf '[req]\ndistinguished_name=dn\nprompt=no\nx509_extensions=v3\n[dn]\nCN=localhost\n[v3]\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n' >srv.cnf
    openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 1 -config srv.cnf >/dev/null 2>&1
    printf 'HTTP/1.0 200 OK\r\n\r\ntls-body' >page
    # a one-shot TLS server: answers with page.  With lsof, on a port the system picks (-accept 0),
    # read back once it listens: a fixed port could be taken (another run, another shell's job of this
    # file), and a fixed half second could pass before it listened on a busy host.  Without lsof, the
    # fixed port and the half second.
    if command -v lsof >/dev/null 2>&1; then
        openssl s_server -quiet -naccept 1 -accept 0 -cert cert.pem -key key.pem <page >/dev/null 2>&1 &
        SPID=$!
        t_track "$SPID"
        port=
        proc.until s_server_port
    else
        port=$((20000 + $$ % 20000))
        openssl s_server -quiet -naccept 1 -accept "$port" -cert cert.pem -key key.pem <page >/dev/null 2>&1 &
        SPID=$!
        t_track "$SPID"
        sleep 0.5
    fi
    printf 'GET / HTTP/1.0\r\n\r\n' >req
}
teardown() { [ -z "${SPID:-}" ] || { kill "$SPID" 2>/dev/null; wait "$SPID" 2>/dev/null; }; servers_stop; }

test_trusted_with_cafile() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.ext -C cert.pem -e err localhost "$port" req resp
    assert_eq 0 $? "$err"
    assert_contains "$(cat resp)" tls-body
}
test_untrusted_fails() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.ext -e err localhost "$port" req resp
    assert_eq 1 $?
    assert_contains "$err" 'certificate verification failed: ' "a self-signed certificate the system does not trust"
}
test_insecure() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.ext -k 127.0.0.1 "$port" req resp
    assert_eq 0 $?
}
test_bad_arguments() { assert_rc 2 "net.tls.ext a 1 req"; assert_rc 2 "net.tls.ext -z a 1 req resp"; assert_rc 2 "net.tls.ext -d x a 1 req resp"; }

# ---- against test/support/http_server.py, which closes without a TLS close_notify (OpenSSL 3 called
# that an error: -ignore_unexpected_eof), with the test CA (ca.pem, leaf.pem for localhost and
# 127.0.0.1) and a leaf for another name (o.pem, other.test) on a second server
need_https() {
    have_openssl_server && net_have_python && make_certs || { skip_on "$TEST_SHELL" "openssl and python3 are needed" && return 0; }
    https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return 0; }
    P1=$HTTPS_PORT
    printf 'GET /final HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n' >req2
    return 1
}
other_server() {
    openssl ecparam -name prime256v1 -genkey -noout -out o.key 2>/dev/null &&
    openssl req -new -key o.key -subj /CN=other.test -out o.csr 2>/dev/null &&
    printf 'subjectAltName=DNS:other.test\nextendedKeyUsage=serverAuth\n' >oext &&
    openssl x509 -req -in o.csr -CA ca.pem -CAkey ca.key -CAcreateserial -sha256 -days 1 -extfile oext -out o.pem 2>/dev/null || return 1
    __os_pid=$HTTPS_PID; HTTPS_PID=
    https_server o.pem o.key || return 1
    P2=$HTTPS_PORT; OTHER_PID=$HTTPS_PID; HTTPS_PID=$__os_pid
}
other_stop() { [ -z "${OTHER_PID:-}" ] || { kill "$OTHER_PID" 2>/dev/null; wait "$OTHER_PID" 2>/dev/null; OTHER_PID=; }; }
body() { tail -c 6 resp2; }

test_no_close_notify() {
    need_https && return 0
    net.tls.ext -C ca.pem -e err localhost "$P1" req2 resp2; assert_eq 0 $? "$err"; assert_eq final "$(body)"
    net.tls.ext -C ca.pem -e err 127.0.0.1 "$P1" req2 resp2; assert_eq 0 $? "an IP address: $err"; assert_eq final "$(body)"
    net.tls.ext -k -e err localhost "$P1" req2 resp2; assert_eq 0 $? "-k: $err"
}
test_error_messages() {
    need_https && return 0
    net.tls.ext -C other.pem -e err localhost "$P1" req2 resp2; assert_eq 1 $?
    assert_contains "$err" 'certificate verification failed: ' "a CA that did not sign the certificate"
    other_server || { fail 'no second server'; return; }
    net.tls.ext -C ca.pem -e err localhost "$P2" req2 resp2; assert_eq 1 $?
    assert_contains "$err" 'certificate verification failed: ' "a certificate for other.test"
    other_stop
    net.tls.ext -k -e err localhost 1 req2 resp2; assert_eq 1 $?; assert_eq 'failed to connect to localhost:1' "$err"
}
# -c: s_client has no connect time limit; one that has shown no sign of a handshake is killed.  The
# fixture accepts the connection and never answers
test_connect_time_limit() {
    need_https && return 0
    net_fixture stall || { fail 'no fixture'; return; }
    time.now t0
    net.tls.ext -k -c 0.5 -e err 127.0.0.1 "$NET_PORT" req2 resp2; assert_eq 1 $?
    time.now t1
    assert_eq 'connection timed out' "$err"
    [ $(( (t1 - t0) / 1000 )) -lt 2500 ] || fail "took $(( (t1 - t0) / 1000 )) ms"
    net.tls.ext -C ca.pem -c 3 -e err localhost "$P1" req2 resp2; assert_eq 0 $? "a handshake in time: $err"; assert_eq final "$(body)"
    assert_rc 2 "net.tls.ext -c x localhost 1 req2 resp2"
}
# -d: the client itself is killed at the deadline, not a subshell around it (that left s_client
# connected to the stalling fixture for its whole 3 s)
test_deadline_kills_the_client() {
    need_https && return 0
    net_fixture stall || { fail 'no fixture'; return; }
    net.tcp.deadline 0.4 dl
    net.tls.ext -k -d "$dl" -e err 127.0.0.1 "$NET_PORT" req2 resp2; assert_eq 1 $?
    assert_eq 'maximum time exceeded' "$err"
    # a killed s_client can stay listed a moment: wait up to 2 s for it to go (the fixture holds the
    # connection 3 s, so one that was not killed is still there)
    proc.until -t 2 _no_client "$NET_PORT"
    _n=$(ps -ax -o command= | grep -c "[s]_client.*127.0.0.1:$NET_PORT")
    assert_eq 0 "$_n" "s_client still running after the deadline"
}
# the host-name check in shell code (net.tls._hostcheck), for an s_client without -verify_hostname:
# forced here on any openssl: the probe found no -verify_hostname or -verify_ip (as on LibreSSL), but
# -ignore_unexpected_eof, which this OpenSSL needs for the test server
test_hostcheck_in_shell() {
    skip_on ksh 'the host check parses the certificate with crypto.x509, not ported to ksh93 yet' && return 0
    need_https && return 0
    case $(openssl s_client -help 2>&1) in *-ignore_unexpected_eof*) __ext_tool_openssl_caps=:eof: ;; *) __ext_tool_openssl_caps=: ;; esac
    net.tls.ext -C ca.pem -e err localhost "$P1" req2 resp2; assert_eq 0 $? "$err"; assert_eq final "$(body)"
    net.tls.ext -C ca.pem -e err 127.0.0.1 "$P1" req2 resp2; assert_eq 0 $? "an IP address: $err"
    other_server || { fail 'no second server'; __ext_tool_openssl_caps=; return; }
    net.tls.ext -C ca.pem -e err localhost "$P2" req2 resp2; assert_eq 1 $?
    assert_eq 'certificate verification failed: certificate hostname does not match' "$err"
    assert_eq '' "$(cat resp2)" "nothing kept from a connection to the wrong host"
    net.tls.ext -C other.pem -e err localhost "$P1" req2 resp2; assert_eq 1 $? "the chain is still s_client's to check"
    other_stop
    __ext_tool_openssl_caps=
}
# macOS's /usr/bin/openssl is LibreSSL: no -verify_hostname, and no check at all without -verify
test_libressl() {
    skip_on ksh 'the host check parses the certificate with crypto.x509, not ported to ksh93 yet' && return 0
    case $(/usr/bin/openssl version 2>/dev/null) in LibreSSL*) ;; *) skip_on "$TEST_SHELL" "/usr/bin/openssl is not LibreSSL" && return 0 ;; esac
    need_https && return 0
    other_server || { fail 'no second server'; return; }
    __t_path=$PATH; PATH=/usr/bin:$PATH; __ext_tool_openssl_caps=
    net.tls.ext -C ca.pem -e err localhost "$P1" req2 resp2; assert_eq 0 $? "$err"; assert_eq final "$(body)"
    net.tls.ext -C other.pem -e err localhost "$P1" req2 resp2; assert_eq 1 $? "the wrong CA"
    assert_contains "$err" 'certificate verification failed: '
    net.tls.ext -C ca.pem -e err localhost "$P2" req2 resp2; assert_eq 1 $? "the wrong host"
    assert_eq 'certificate verification failed: certificate hostname does not match' "$err"
    PATH=$__t_path; __ext_tool_openssl_caps=
    other_stop
}

# ---- performance ------------------------------------------------------------

test_perf() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    assert_perf 60000 1 "net.tls.ext -C cert.pem localhost $port req resp"   # one handshake (openssl)
}
