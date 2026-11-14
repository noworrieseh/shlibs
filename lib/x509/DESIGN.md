# lib/x509: certificate chain verification

`x509.verify HOST CABUNDLE CHAINFILE` checks the PEM chain in CHAINFILE (the server's certificate
first) for HOST against the PEM trust anchors in CABUNDLE. Status 0 valid; 1 invalid, with the reason in
`X509_ERROR` (e.g. `certificate hostname does not match`, `cannot read nope.pem`); 2 usage.

Pure bash 4.3+ (`verify.bash`, bashcurl's `bash_cert.sh` renamed: `bcert_` became `__x509_`,
`BCERT_ERROR` became `X509_ERROR`). The default file, for the other shells, fails with status 2: use
`openssl verify` there, or `net.tlsexchange`, which checks certificates itself.

What it checks: DER parsing of each certificate (an unknown critical extension is rejected), the
validity dates, HOST against the subjectAltName DNS names (a leading `*.` wildcard label) or IP
addresses (a SAN is required; the common name is not used), extended key usage serverAuth and key
usage digitalSignature on the leaf, issuers that are CAs (with keyCertSign when key usage is present),
issuer/subject linking to an anchor in CABUNDLE, and the signatures: ECDSA P-256 and P-384 with
SHA-256/384, and RSA PKCS#1 v1.5 and PSS.

## Decisions

- **Slow by nature.** Elliptic-curve and RSA arithmetic in shell integers takes about 11 s for a
  two-certificate P-256 chain, so lib/tls checks the chain after the connection is closed, not during
  the handshake, to avoid the server timing out.
- `TLS_DEBUG=1` prints the steps on stderr.

Tests: `test/unit/x509` (certificates from `test/support/certs.sh`; they need openssl to be made, and
the bash tests take about a minute).
