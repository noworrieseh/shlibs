# import: net.tls.tlsexchange

have_openssl_server() { command -v openssl >/dev/null 2>&1; }
setup() {
    have_openssl_server || return 0
    openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 1 -subj /CN=localhost \
        -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' >/dev/null 2>&1
    printf 'HTTP/1.0 200 OK\r\n\r\ntls-body' >page
    # a one-shot TLS server: answers with page
    port=$((20000 + $$ % 20000))
    openssl s_server -quiet -naccept 1 -accept "$port" -cert cert.pem -key key.pem <page >/dev/null 2>&1 &
    SPID=$!
    sleep 0.5
    printf 'GET / HTTP/1.0\r\n\r\n' >req
}
teardown() { [ -z "${SPID:-}" ] || { kill "$SPID" 2>/dev/null; wait "$SPID" 2>/dev/null; }; }

test_trusted_with_cafile() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.tlsexchange -C cert.pem -e err localhost "$port" req resp
    assert_eq 0 $? "$err"
    assert_contains "$(cat resp)" tls-body
}
test_untrusted_fails() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.tlsexchange -e err localhost "$port" req resp
    assert_eq 1 $?
    assert_eq 'TLS connection failed' "$err"
}
test_insecure() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    net.tls.tlsexchange -k 127.0.0.1 "$port" req resp
    assert_eq 0 $?
}
test_bad_arguments() { assert_rc 2 "net.tls.tlsexchange a 1 req"; assert_rc 2 "net.tls.tlsexchange -z a 1 req resp"; assert_rc 2 "net.tls.tlsexchange -d x a 1 req resp"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    have_openssl_server || { skip_on "$TEST_SHELL" "openssl is needed" && return 0; }
    assert_perf 60000 1 "net.tls.tlsexchange -C cert.pem localhost $port req resp"   # one handshake (openssl)
}
