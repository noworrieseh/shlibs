# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) make_certs: an ECDSA P-256 test CA (ca.pem) and a leaf for localhost and 127.0.0.1
# (leaf.pem, leaf.key) in the current directory, plus a second, unrelated CA (other.pem).
# tls_server PORTVAR: start openssl s_server -www (TLS 1.3) with the leaf; TLS_SPID; tls_server_stop.
# make_more_certs (after make_certs): leaf384.pem/.key, a P-384 leaf for localhost signed by ca.pem; and an
# RSA chain: rsaca.pem (RSA-2048 CA, self-signed) and rsaleaf.pem/.key (RSA-2048, localhost, signed by
# rsaca with sha256WithRSAEncryption), and rsaleaf384.pem, the same key signed with sha384WithRSAEncryption.
have_openssl() { command -v openssl >/dev/null 2>&1; }
# _mk_ca KEYFILE CN OUTFILE: a self-signed CA certificate for the key.  The extensions come from a config
# file of our own: OpenSSL 1.1's default openssl.cnf already adds basicConstraints, and -addext on top of
# that gives a certificate with the extension twice, which is not accepted as a CA ("unable to get local
# issuer certificate").
_mk_ca() {
    printf '[req]\ndistinguished_name=dn\nprompt=no\nx509_extensions=v3\n[dn]\nCN=%s\n[v3]\nbasicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign\n' "$2" >"$3.cnf" &&
    openssl req -x509 -new -key "$1" -sha256 -days 2 -config "$3.cnf" -out "$3" 2>/dev/null
}
make_certs() {
    openssl ecparam -name prime256v1 -genkey -noout -out ca.key 2>/dev/null &&
    _mk_ca ca.key TestCA ca.pem &&
    openssl ecparam -name prime256v1 -genkey -noout -out other.key 2>/dev/null &&
    _mk_ca other.key OtherCA other.pem &&
    openssl ecparam -name prime256v1 -genkey -noout -out leaf.key 2>/dev/null &&
    openssl req -new -key leaf.key -subj /CN=localhost -out leaf.csr 2>/dev/null &&
    printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\n' >ext &&
    openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -sha256 -days 1 -extfile ext -out leaf.pem 2>/dev/null
}
tls_server() {
    __ts_port=$((30000 + $$ % 20000))
    openssl s_server -quiet -tls1_3 -accept "$__ts_port" -cert leaf.pem -key leaf.key -www >/dev/null 2>&1 &
    TLS_SPID=$!
    t_track "$TLS_SPID"
    sleep 0.5
    eval "$1=\$__ts_port"
}
tls_server_stop() { [ -z "${TLS_SPID:-}" ] || { kill "$TLS_SPID" 2>/dev/null; wait "$TLS_SPID" 2>/dev/null; TLS_SPID=; }; }
make_more_certs() {
    printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\n' >ext &&
    openssl ecparam -name secp384r1 -genkey -noout -out leaf384.key 2>/dev/null &&
    openssl req -new -key leaf384.key -subj /CN=localhost -out leaf384.csr 2>/dev/null &&
    openssl x509 -req -in leaf384.csr -CA ca.pem -CAkey ca.key -CAcreateserial -sha256 -days 1 -extfile ext -out leaf384.pem 2>/dev/null &&
    openssl genrsa -out rsaca.key 2048 2>/dev/null &&
    _mk_ca rsaca.key TestRSACA rsaca.pem &&
    openssl genrsa -out rsaleaf.key 2048 2>/dev/null &&
    openssl req -new -key rsaleaf.key -subj /CN=localhost -out rsaleaf.csr 2>/dev/null &&
    openssl x509 -req -in rsaleaf.csr -CA rsaca.pem -CAkey rsaca.key -CAcreateserial -sha256 -days 1 -extfile ext -out rsaleaf.pem 2>/dev/null &&
    openssl x509 -req -in rsaleaf.csr -CA rsaca.pem -CAkey rsaca.key -CAcreateserial -sha384 -days 1 -extfile ext -out rsaleaf384.pem 2>/dev/null
}
