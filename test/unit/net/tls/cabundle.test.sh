# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.cabundle

test_first_readable_bundle() {
    : >a.pem; : >b.pem
    net.tls.cabundle v '' /nonexistent a.pem; assert_eq 0 $?; assert_eq a.pem "$v"
    SSL_CERT_FILE=b.pem; net.tls.cabundle v /nonexistent; assert_eq b.pem "$v" "\$SSL_CERT_FILE"; unset SSL_CERT_FILE
    net.tls.cabundle v . a.pem; assert_eq a.pem "$v" "a directory is not a bundle"
    assert_rc 2 "net.tls.cabundle 'bad name' a.pem"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : >a.pem
    assert_perf 2000 20 "net.tls.cabundle v a.pem"
}
