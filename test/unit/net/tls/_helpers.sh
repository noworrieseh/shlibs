# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) helpers for the tls session tests: an HTTPS server (test/support/http_server.py --tls,
# HTTP/1.1 keep-alive) with the test CA's leaf certificate.
#   ka_ready          status 0 when the server is up (bash, 3.2 included, zsh or sh; openssl and python3 found)
#   rq METHOD PATH    write a keep-alive request for PATH to the file req
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

pure_crypto() { case $TEST_SHELL in bash|bash3|zsh|dash|ksh) return 0 ;; *) return 1 ;; esac; }

ka_ready() {
pure_crypto && have_openssl && net_have_python || return 1
[ -n "${HTTPS_PORT:-}" ] && return 0
make_certs && https_server leaf.pem leaf.key
}
rq() { printf '%s %s HTTP/1.1\r\nHost: localhost\r\nConnection: keep-alive\r\n\r\n' "$1" "$2" >req; }
