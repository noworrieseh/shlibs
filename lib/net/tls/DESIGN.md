# lib/net/tls: pure-bash TLS 1.3 client

| function | meaning |
|---|---|
| `net.tls.open HOST PORT SNI [CA_BUNDLE] [INSECURE]` | connect and do the handshake; the connection stays open (one at a time). No certificate check |
| `net.tls.exchange REQUEST_FILE RESPONSE_FILE [HEAD]` | send an HTTP request on it and save exactly one response (framed by Content-Length, chunked, or the close); `TLS_REUSABLE`, `TLS_GOT` |
| `net.tls.verify [-s]` | check the chain for SNI against CA_BUNDLE (lib/x509) and the CertificateVerify signature; `-s` the signature only (a chain already checked) |
| `net.tls.close` | close_notify and close |
| `net.tls.isopen` | status 0 while a connection is open |
| `net.tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]` | one connection: open, the request, everything until the server closes, close, verify; RESPONSE_FILE only when the check passes |

Status 0 ok, 1 failure (`TLS_ERROR`), 2 usage, or a shell other than bash 4.3+ (the default `session`
file has stubs). The code is in `session.bash`; the per-function files only import it.

It is bashcurl's `tls_bash.sh` (`tb_` became `__net_tls_`, `TB_ERR` `TLS_ERROR`), on lib/net
(`net.tcp.open`, `net.tcp.recv`, `net.tcp.close`) and lib/crypto. `net.http.fetch -T bash` and `cmd.curl --tls bash` use
it; everywhere else https goes through openssl (`net.tls.tlsexchange`).

Supported: TLS 1.3 only, the `TLS_AES_128_GCM_SHA256` cipher suite, the X25519 key share, SNI, and the
server's ECDSA or RSA signatures; HTTP/1.1 keep-alive through `net.tls.exchange`. No session resumption,
no client certificates, no HelloRetryRequest, no time limits. Signature schemes offered: ECDSA
P-256 and P-384, RSA-PSS and RSA PKCS#1 with SHA-256.

## Decisions

- **Certificates are checked after the socket is closed.** Verification used to take longer than
  servers wait (11 s and more per signature; now seconds for a whole chain, see Costs); the chain and
  the CertificateVerify transcript are kept and checked at the end; RESPONSE_FILE is written only when
  the check passes.
- **A kept connection is checked while it works.** `net.tls.open` leaves the certificate unchecked and
  keeps what the check needs; `net.http.fetch -K` runs `net.tls.verify` in a background subshell (on another
  core: it is CPU work) while requests go on, and `net.http.verify` waits for it. A subshell gets a copy
  of the session; `__net_tls_detach` closes its copy of the socket first, so the parent's close is the
  only one. Nothing from the connection is to be trusted before the check passes: `net.http.crawl`
  stages the files and moves them into place after it.
- **Costs** (bash 5.3, Apple silicon, after the lib/crypto and lib/x509 arithmetic was rewritten as
  generated expressions): for example.com, an insecure fetch takes about 1.7 s (the handshake is most
  of it: two X25519 operations, about 0.2 s each, and the transcript hashes) and a verified one about
  5.6 s (the chain there is one P-256, two P-384 and one RSA signature, plus the P-256
  CertificateVerify: about 4 s, see lib/x509). AES-GCM is about 0.5 ms per 16-byte block each way.
  Before: a handshake about 17 s, 65 s to check example.com's chain, 1 ms per byte.
  Keep-alive pays the handshake and the check once per connection. A record is encrypted once: the
  header's length is the plaintext's plus 16, known before encrypting (the original encrypted every
  record twice to learn it).
- **One connection at a time**: the session is globals; a second `net.tls.open` closes the first.
- **No time limits**: the handshake cannot be made to stop at a deadline without a watchdog process per
  record, so lib/net/http refuses `-c`, `-m` and `-x` with this engine.
- **Errors are returned, not printed**: the original printed `TB_ERR` on stderr; callers print
  `TLS_ERROR` if they want to.

Tests: `test/unit/net/tls` (an `openssl s_server -tls1_3` from `test/support/certs.sh` for `net.tls.fetch`, and
`test/support/http_server.py --tls` for keep-alive, with `/conns` counting connections; bash only;
several minutes).
