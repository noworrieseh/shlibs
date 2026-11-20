# lib/net/tls: pure-shell TLS 1.3 client (bash, 3.2 included, and zsh)

| function | meaning |
|---|---|
| `net.tls.open HOST PORT SNI [CA_BUNDLE] [INSECURE]` | connect and do the handshake; the connection stays open (one at a time). No certificate check |
| `net.tls.exchange REQUEST_FILE RESPONSE_FILE [HEAD]` | send an HTTP request on it and save exactly one response (framed by Content-Length, chunked, or the close); `TLS_REUSABLE`, `TLS_GOT` |
| `net.tls.verify [-s]` | check the chain for SNI against CA_BUNDLE (`crypto.x509.verify_chain`) and the CertificateVerify signature; `-s` the signature only (a chain already checked) |
| `net.tls.close` | close_notify and close |
| `net.tls.isopen` | status 0 while a connection is open |
| `net.tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]` | one connection: open, the request, everything until the server closes, close, verify; RESPONSE_FILE only when the check passes |

Status 0 ok, 1 failure (`TLS_ERROR`), 2 usage, or a shell other than bash and zsh, that is sh (the default
`session` file has stubs). The code is in `session.bash` and `session.zsh` (see "zsh" below); the
per-function files only import it. The certificate checks are lib/crypto/x509's public functions
(`crypto.x509.verify_chain`, with a LEAFMAP that gives the leaf's key, and `crypto.x509.parse` for
`-s`), and the signatures lib/crypto/sig's; the session's own parts are the Certificate message
(`__net_tls_certificate_list`, into an array of hex DER certificates) and the CertificateVerify check
(`__net_tls_certificate_verify`), which were in x509 until it got a public API. `fetch.bash` reads the
request and copies the response with `data.array.*`; `.zsh` sources it unchanged.

It is bashcurl's `tls_bash.sh` (`tb_` became `__net_tls_`, `TB_ERR` `TLS_ERROR`), on lib/net
(`net.tcp.open`, `net.tcp.recv`, `net.tcp.close`) and lib/crypto. It is "the shell TLS engine": the
default https engine of `net.http.fetch` (`-T shell`), `net.requests` (`-E shell`), `cmd.curl` and
`cmd.wget` (`--tls=shell`) wherever it can do the request; everywhere else https goes through openssl
(`net.tls.openssl`). Two small functions, which load nothing else, serve that choice:
`net.tls.available` (status 0 in bash and zsh; `available.bash`, `available.zsh`, and a default
that says no) and `net.tls.cabundle VAR [FILE...]` (the first readable CA bundle: each FILE,
`$SSL_CERT_FILE`, then the usual system paths), since the engine has no trust store of its own.
`net.tls.openssl` is the openssl transport (lib/net/tcp/DESIGN.md, "Which openssl"); `_hostcheck` is its
host-name check for an s_client without `-verify_hostname` (LibreSSL), on lib/crypto/x509.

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
- **CertificateVerify is signed over the SHA-256 transcript hash for every scheme.** RFC 8446 4.4.3:
  the signed content holds Transcript-Hash, the cipher suite's hash (SHA-256: the client offers only
  TLS_AES_128_GCM_SHA256); the signature scheme only says how that content is hashed and signed. The
  code that came from x509 hashed the transcript with SHA-384 for ecdsa_secp384r1_sha384 (1283), so
  every server with a P-384 key failed with "CertificateVerify signature failed"; a scheme that does
  not fit the leaf's key type is now an error of its own.
- **Costs** (bash 5.3, Apple silicon, after the lib/crypto and lib/x509 arithmetic was rewritten as
  generated expressions): for example.com, an insecure fetch takes about 1.7 s (the handshake is most
  of it: two X25519 operations, about 0.2 s each, and the transcript hashes) and a verified one about
  5.6 s (the chain there is one P-256, two P-384 and one RSA signature, plus the P-256
  CertificateVerify: about 4 s, see lib/crypto/sig). AES-GCM is about 0.5 ms per 16-byte block each way.
  Before: a handshake about 17 s, 65 s to check example.com's chain, 1 ms per byte.
  Keep-alive pays the handshake and the check once per connection. A record is encrypted once: the
  header's length is the plaintext's plus 16, known before encrypting (the original encrypted every
  record twice to learn it).
- **One connection at a time**: the session is globals; a second `net.tls.open` closes the first.
  They are set up only the first time the session file is sourced, so sourcing it again (an import
  that does not see the module as loaded) keeps an open connection: when the loader's
  "already imported" check was off, every `net.http.fetch -K` re-sourced it, forgot its connection
  (leaking the descriptor) and connected again.
- **`net.tls.verify -s` parses the leaf itself.** It skips the chain because the same chain is being
  checked elsewhere, often in another background subshell, so it cannot count on that check's
  parsed key: it parses the leaf certificate (no signatures) for the CertificateVerify key. Before,
  a second connection to the same server failed with "CertificateVerify signature failed".
- **No time limits**: the handshake cannot be made to stop at a deadline without a watchdog process per
  record, so lib/net/http refuses `-c`, `-m` and `-x` with this engine.
- **Errors are returned, not printed**: the original printed `TB_ERR` on stderr; callers print
  `TLS_ERROR` if they want to.


## bash 3.2

`session.bash` and `fetch.bash` are one text for every bash from 3.2: no namerefs, so an array argument
is a name, read and written with `eval` (`eval "_ra_nonce=(\"\${$2[@]}\")"`, `eval "$6=(...)"`),
and the header text is lowered with `str.lower`, not `${text,,}`. The names passed down to lib/crypto
are the caller's own (lib/crypto's locals are prefixed, `_gc_...`, so they cannot hide them), and each
function's working arrays carry its prefix (`_ra_`, `_rd_`, `_tcl_` ...) so that a caller's name never
resolves to one of them. bash 3.2 has the rest: `local -a NAME=(...)`, `+=`, `${a[@]:i:n}`,
`printf -v`, `[[ =~ ]]` with `BASH_REMATCH`, and `read -d '' -n N -u FD` for `net.tcp.recv`. The
socket is `net.tcp.open.bash`'s 3.2 branch (the first free descriptor from 10). Before bash 4.3 every
lib/crypto `.bash` file declines and its portable default runs, which is the main cost: about 1.2 to
1.4 times bash 5.3 (table below), and a verified fetch on loopback in about 3 s against 2 s.

## zsh

`session.zsh` is the protocol code of `session.bash` written again for zsh, step for step (same
functions, same globals, same messages), on the zsh crypto files; `fetch.zsh` sources `fetch.bash`,
which only calls session functions. Unlike lib/crypto/x509 and lib/crypto/sig, where the bash text is
rewritten when it is loaded, the session is small enough (640 lines) to keep in two plain files, and the zsh one uses
zsh's own tools where they make a difference:

- **arrays by name**: `"${(@P)${:-$NAME[@]}}"` reads a caller's byte array whatever `ksh_arrays` is;
  results go back with `data.array.fill` (bytes never start with `-`) and `${(P)NAME::=VALUE}`.
  `data.array.slice` copies arrays by name and `data.array.concat` appends one to the byte-array
  writer, so it no longer needs a nameref. Working arrays in both `session.bash` and `session.zsh`
  are `data.array` arrays, as AGENTS.md requires.
- **options**: each function that indexes arrays sets `localoptions ksh_arrays c_precedences` (the
  offsets are 0-based); `__net_tls_wrap` adds `typeset_silent` and `unset` (the bash code's `set +u`).
- **the HTTP scans**: `__net_tls_findcrlf` jumps to the next CR with the subscript flag
  `${__TLS_S_BUF[(ib:FROM+1:)13]}` (its start counts from 1 even under `ksh_arrays`, its result from
  0) instead of testing every byte; header text is one printf of octal escapes, not one per byte;
  the record padding goes with `${pt[(I)<1->]}` (the last nonzero byte); `${(L)text}` and
  `bash_rematch` for the headers. `status` is a read-only special parameter in zsh, so the status
  code is `code`.
- **lib/net/tcp**: `net.tcp.recv.zsh` turned bytes into numbers one character at a time, appending
  to a string: 1.7 s for a full 16 KB record. One printf over all the characters
  (`"'"${^chars}`) takes about 10 ms (see lib/net/tcp/DESIGN.md).

Costs (zsh 5.9 and bash 5.3, Apple silicon, the test servers on loopback, from the `test_perf`
figures; bash 3.2 below the table):

| | zsh | bash |
|---|---|---|
| `net.tls.open` (handshake) | 0.22 s | 0.45 s |
| `net.tls.fetch`, insecure | 0.31 s | 0.75 s |
| `net.tls.exchange`, a 160-byte response | 9 ms | 15 ms |
| `crypto.x509.verify`, the P-256 test chain | 0.44 s | 0.35 s |

bash 3.2 against bash 5.3 in one run of both (`test/run.sh -v -s "bash3 bash" net.tls`, so the two
shared the machine and both figures are above the table's): `net.tls.open` 0.87 s and 0.73 s,
`net.tls.fetch` (insecure) 1.43 s and 1.13 s, `net.tls.exchange` 36 ms and 23 ms, `net.tls.verify -s`
0.66 s and 0.48 s.

Tests: `test/unit/net/tls` (an `openssl s_server -tls1_3` from `test/support/certs.sh` for `net.tls.fetch`, and
`test/support/http_server.py --tls` for keep-alive, with `/conns` counting connections; `verify.test.sh`
also runs a P-384 leaf (scheme 1283) and an RSA chain (2052, PKCS#1 chain signatures) from
`make_more_certs`; bash, bash3 and zsh (`pure_crypto`); several minutes).
