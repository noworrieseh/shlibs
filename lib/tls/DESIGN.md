# lib/tls: pure-bash TLS 1.3 client

`tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]` makes one TLS 1.3
connection, sends REQUEST_FILE, saves the decrypted response in RESPONSE_FILE, then checks the server's
certificate chain for SNI against CA_BUNDLE (lib/x509) unless INSECURE is 1. Status 0 ok, 1 failure
(`TLS_ERROR`), 2 usage, or a shell other than bash 4.3+ (the default file).

It is bashcurl's `tls_bash.sh` (`tb_` became `__tls_`, `TB_ERR` `TLS_ERROR`), on lib/net
(`net.open`, `net.recv`, `net.close`) and lib/crypto. `http.fetch -T bash` and `cmd.curl --tls bash` use
it; everywhere else https goes through openssl (`net.tlsexchange`).

Supported: TLS 1.3 only, the `TLS_AES_128_GCM_SHA256` cipher suite, the X25519 key share, SNI, and the
server's ECDSA or RSA signatures; one request and its response per connection. No session resumption,
no client certificates, no HelloRetryRequest, no time limits. Signature schemes offered: ECDSA
P-256 and P-384, RSA-PSS and RSA PKCS#1 with SHA-256.

## Decisions

- **Certificates are checked after the socket is closed.** Verification takes about 11 s (lib/x509),
  longer than servers wait; the chain and the CertificateVerify transcript are kept and checked at the
  end; RESPONSE_FILE is written only when the check passes. An insecure
  fetch takes about 20 s, a verified one about 45 s.
- **No time limits**: the handshake cannot be made to stop at a deadline without a watchdog process per
  record, so lib/http refuses `-c`, `-m` and `-x` with this engine.
- **Errors are returned, not printed**: the original printed `TB_ERR` on stderr; callers print
  `TLS_ERROR` if they want to.

Tests: `test/unit/tls` (an `openssl s_server -tls1_3` from `test/support/certs.sh`; bash only; several
minutes).
