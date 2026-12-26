<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/tls: pure-shell TLS 1.3 client (bash, 3.2 included, zsh and sh)

| function | meaning |
|---|---|
| `net.tls.open HOST PORT SNI [CA_BUNDLE] [INSECURE] [PROXY]` | connect and do the handshake; the connection stays open (one at a time). No certificate check. With PROXY (`host:port` of an HTTP proxy) the connection is to the proxy, which is asked for a tunnel to HOST:PORT first ("Through an HTTP proxy" below) |
| `net.tls.exchange REQUEST_FILE RESPONSE_FILE [HEAD]` | send an HTTP request on it and save exactly one response (framed by Content-Length, chunked, or the close); `TLS_REUSABLE`, `TLS_GOT`. Both are streamed: the request is read 16 KB at a time (`fs.stream`), the response written as it is parsed, so neither is ever in memory whole (see Decisions) |
| `net.tls.verify [-s]` | check the chain for SNI against CA_BUNDLE (`crypto.x509.verify_chain`) and the CertificateVerify signature; `-s` the signature only (a chain already checked) |
| `net.tls.close` | close_notify and close |
| `net.tls.isopen` | status 0 while a connection is open |
| `net.tls.engine [-k] [-C CAFILE] [-x] [-t] ENGINEVAR [CAVAR]` | the default engine for an https request: shell when it can do it (no proxy, no time limit, a CA bundle given, found or not needed), else ext; CAVAR the bundle the shell engine trusts |
| `net.tls.check.start [-b] CHECKS CAFILE` / `.wait CHECKS [ERRVAR]` / `.pending CHECKS` / `.kill CHECKS` | check the open connection's certificate, in the background with `-b`, remembering the chains checked in CHECKS (a map the caller made): a known chain costs only `net.tls.verify -s` |
| `net.tls.extopen [-k] [-C CAFILE] [-x PROXY] HOST PORT PREFIX HANDLEVAR` | a kept connection through `ext.tls`, as a `net.tcp.helper` connection |
| `net.tls.handshakewatch HANDLE SECONDS FLAGFILE VAR` | the connect time limit of such a connection: kill it when, at the limit, the external client has shown no sign of a handshake |
| `net.tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]` | deprecated (lib/deprecated/net/tls/fetch; its only caller was the deprecated net.http.client; `shlibs.import net.tls` no longer imports it): one connection: open, the request, everything until the server closes, close, verify; RESPONSE_FILE only when the check passes (the response is streamed to `RESPONSE_FILE.part.PID`, mode 600, and moved into place after the check; every failure removes it) |

Status 0 ok, 1 failure (`TLS_ERROR`), 2 usage, or a shell with no port (the default `session` file has
stubs). The code is in `session.bash`, `session.zsh` and `session.dash` (see "zsh" and "POSIX sh" below);
the per-function files only import it. The certificate checks are lib/crypto/x509's public functions
(`crypto.x509.verify_chain`, with a LEAFMAP that gives the leaf's key, and `crypto.x509.parse` for
`-s`), and the signatures lib/crypto/sig's; the session's own parts are the Certificate message
(`__net_tls_certificate_list`, into an array of hex DER certificates) and the CertificateVerify check
(`__net_tls_certificate_verify`), which were in x509 until it got a public API. `fetch.bash` reads the
request and copies the response with `data.array.*`; `.zsh` and `.dash` are the same steps in the
shells' own syntax.

It is bashcurl's `tls_bash.sh` (`tb_` became `__net_tls_`, `TB_ERR` `TLS_ERROR`), on lib/net
(`net.tcp.open`, `net.tcp.recv`, `net.tcp.close`) and lib/crypto. It is "the shell TLS engine": the
default https engine of `net.http.requests` (`-E shell`, as used by `cmd.curl` and `cmd.wget`), and what
`net.http.client.fetch` chooses where it can do the request; that older client uses ext
(`net.tls.ext`) elsewhere. With no `--tls`, both commands use the shell engine: an https proxy is
a CONNECT the engine makes itself (`net.tls.open`'s PROXY, below), while a time limit still needs `--tls ext`. Two small
functions, which load nothing else, serve that choice:
`net.tls.available` (status 0 in bash, zsh and ksh, and in sh with a TCP connector;
`available.bash`, `available.zsh`, `available.ksh`, `available.dash`, and a default that says no) and
`net.tls.cabundle VAR [FILE...]` (the first readable CA bundle: each FILE,
`$SSL_CERT_FILE`, then the usual system paths), since the engine has no trust store of its own.
`net.tls.ext` is the external TLS transport (lib/net/tcp/DESIGN.md, "Which external client"); `_hostcheck` is its
host-name check for a client without a name-check option, on lib/crypto/x509. In sh,
`available.dash` says yes when a connector in `ext.tcp.connect` is installed (or the one named by
`net.tcp.tool`, which replaces that order for the check): the engine itself never calls an external TLS client or a
connector directly, it uses `net.tcp.open`; only the test servers use openssl. The external
transport's implementation is `__net_tls_extengine`, with `SHLIBS_ALIAS` pointing `net.tls.ext` at
it: `__net_tls_ext` is already the ClientHello extension helper in the session files, and importing
the transport must not overwrite it (in zsh that sent a ClientHello the server rejected with a TLS
alert before ServerHello).

Supported: TLS 1.3 only, the `TLS_AES_128_GCM_SHA256` cipher suite, the X25519 key share, SNI, and the
server's ECDSA or RSA signatures; HTTP/1.1 keep-alive through `net.tls.exchange`. No session resumption,
no client certificates, no HelloRetryRequest, no time limits. Signature schemes offered: ECDSA
P-256 and P-384, RSA-PSS and RSA PKCS#1 with SHA-256.

## Decisions

- **Streaming (IO.md section 7.1).** `exchange` used to collect the whole response in `__TLS_S_BUF`, copy
  the framed part out and write it at the end (in memory twice), and to read the whole request file into
  one array and slice 16 KB records out of it (each slice costs the array's size: 12 s for 1 MB in
  bash). Now the request goes out a record at a time (`__net_tls_sendfile`: the request file is opened
  on a descriptor with `io.fd.open` and read 16 KB at a time (`io.each io.fd.read` in bash and zsh,
  `io.fd.readwords` in `session.dash`, which ksh shares); it is a
  sequential read of a file this call just wrote, so `fs.stream`'s check for a file that changed is not
  needed and net.tls does not depend on lib/fs for it), and the
  response file is written as the framing is parsed: the header block once it is complete
  (`__net_tls_flush`), then the body a record at a time (`__net_tls_stream` for a length or a chunk,
  `__net_tls_drain` until the close). The buffer holds a header block, a chunk-size line or one record.
  The framing rules did not change; the response file is truncated first, so after a failure it holds
  what came. `fetch` streams through `__net_tls_drain` into its `.part` file. The same change is in
  `session.bash`, `.zsh` and `.dash`; `test_large_bodies` (exchange) covers 40 KB with a length, 50 KB
  chunked with chunks across records, 40 KB until the close and a 40 KB request, in every shell. It took
  over 15 minutes under dash and was skipped there until the records became lists (next entry); it runs
  in about 2.5 minutes now.

- **Records as lists (dash and ksh).** In `session.dash`, which ksh shares, a record is never an array. A
  40 KB `GET /big` under dash once took 322 s: 173 s decrypting (67 s for the first 16 KB record), 102 s in
  `__net_tls_fill` slicing and concatenating the record between arrays, 45 s in `__net_tls_flush`, under 2 s
  reading. Both causes come from dash's emulation of arrays with one variable per element. The portable
  `data.array.slice` and `concat` were quadratic (16 KB took 7.4 s; fixed, see lib/data/array/DESIGN.md), and
  dash slows every variable access as more variables exist (with 16,384 other variables a `data.array.get`
  goes from 33 to 100 us and an AES block from 1.4 to 16 ms; lib/crypto/DESIGN.md). So a record is read with
  `io.fd.readwords` as a list of byte values (`__net_tls_read_record_w`: its type, header and payload as
  strings), split into ciphertext and tag with string operations, decrypted by `__crypto_aead_gcm_run`
  (lists in, lists out) and stripped of its zero padding and content-type byte as a string
  (`__net_tls_fillw`). `__net_tls_stream` and `__net_tls_drain` write a record's list to the response file with
  `__net_tls_putwords` (a `printf` of octal escapes, as `data.bytes.write` does); only the bytes of a record
  that run past a length go into `__TLS_S_BUF`, and `__net_tls_fill`, used to find the end of a header block,
  appends a record to it. A request goes out the same way: `__net_tls_sendfile` reads 16 KB lists and
  `__net_tls_send_words` encrypts and writes each. The handshake still uses arrays, being small. The steps
  that differ in ksh, the descriptor to read and the write (dash goes through the connector handle), are
  `__net_tls_rfd` and `__net_tls_sendwords`, replaced in `session.ksh`. Measured after the change, with a
  host load of about 5: exchange.test.sh took 154 s under dash and 27 s under ksh. Tests: words.test.sh
  (`__net_tls_putwords`, `__net_tls_nonce_words`, the ksh closed-peer write) and the exchange tests.

- **Certificates are checked after the socket is closed.** Verification used to take longer than
  servers wait (11 s and more per signature; now seconds for a whole chain, see Costs); the chain and
  the CertificateVerify transcript are kept and checked at the end; RESPONSE_FILE is written only when
  the check passes.
- **A kept connection is checked while it works.** `net.tls.open` leaves the certificate unchecked and
  keeps what the check needs; `net.http.client.fetch -K` runs `net.tls.verify` in a background subshell (on another
  core: it is CPU work) while requests go on, and `net.http.client.verify` waits for it. A subshell gets a copy
  of the session; `__net_tls_detach` closes its copy of the socket first, so the parent's close is the
  only one. Nothing from the connection is to be trusted before the check passes: both crawlers stage
  the files and move them into place after it.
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
  "already imported" check was off, every `net.http.client.fetch -K` re-sourced it, forgot its connection
  (leaking the descriptor) and connected again.
- **`net.tls.verify -s` parses the leaf itself.** It skips the chain because the same chain is being
  checked elsewhere, often in another background subshell, so it cannot count on that check's
  parsed key: it parses the leaf certificate (no signatures) for the CertificateVerify key. Before,
  a second connection to the same server failed with "CertificateVerify signature failed".
- **No time limits**: the handshake cannot be made to stop at a deadline without a watchdog process per
  record, so lib/deprecated/net/http/client refuses `-c`, `-m` and `-x` with this engine.

- **Through an HTTP proxy** (`net.tls.open`'s PROXY, `_proxyconnect`). An https request through an
  `http://` proxy is a plain TCP connection to the proxy, a `CONNECT HOST:PORT` and, after a 2xx reply, the
  TLS handshake on the same descriptor: the tunnel is a byte pipe, so nothing in the handshake, the
  record layer or `net.tls.exchange` knows it is there. The proxy sees ciphertext only; SNI and the
  certificate check (`net.tls.verify`) are the server's, never the proxy's (a test opens through the
  fixture proxy with a CA bundle and verifies). It replaces the local `ext.tcp.forward` relay
  (socat, ncat or python3 started per connection) that `net.http.requests` used to start for the shell
  engine, so a proxied request needs nothing beyond what the engine needs already (in sh, the TCP
  connector). `_proxyconnect` is one default file in POSIX syntax for all three sessions, on
  `net.tcp.send` and `net.tcp.recv` only, which take a descriptor in bash and zsh and the connection
  handle in sh; the three `__net_tls_open_impl`s differ only in where they call it (sh calls it after
  `__net_tls_sh_remap`, so the handle is the one the handshake keeps). The reply is read one byte at a
  time and no further than the empty line that ends its head (a bare LF counts as a line end), so the
  next byte on the descriptor is the tunnel's; at most 64 KB are read, and the status line (the first,
  printable bytes, 200 at most) is kept for the message. Anything 2xx is a tunnel (`HTTP/1.0` or
  `1.1`); otherwise `net.tls.open` fails with `proxy HOST:PORT refused CONNECT to H:P: HTTP/1.1 407 ...`,
  `proxy ... closed the connection before answering CONNECT`, or `failed to connect to proxy H:P`, and
  the descriptor is closed. An IPv6 target is bracketed in the CONNECT line. Costs: one round trip and
  about 40 to 150 one-byte reads (bash's `read -n 1`, about 2.7 ms per `dd | od` in dash), against a
  handshake of 0.2 to 3.7 s. Not done: an `https://` proxy (two TLS sessions; the session is one set of
  globals, so it cannot carry another), credentials (`Proxy-Authorization`; `net.http.proxy.pick`
  refuses a proxy with them), SOCKS, and a time limit on the CONNECT (the engine has none).
- **Errors are returned, not printed**: the original printed `TB_ERR` on stderr; callers print
  `TLS_ERROR` if they want to.


## Shared by the clients

net.http.client and net.http.requests used to have their own copies of these:

- **`engine`** is the default both follow. An engine a caller was told to use (`-T shell`, `-E shell`) is
  the caller's to refuse with a reason.
- **`check`**: a full check takes about 0.7 s for a P-256 test chain and 4 s for example.com's, so a
  client checks each new connection once, and remembers its chain per CA bundle (CHECKS's `chains`,
  "|CAFILE|CHAIN|" each): a reconnect to the same server only checks the CertificateVerify signature. The
  chain is remembered when the check starts, so a reconnect during a background check does not start a
  second full one; a failed check forgets them all. A background check is started with `proc.start`
  (no descriptor of the caller's above 2, stdin /dev/null), runs `__net_tls_detach` and the check, writes
  "STATUS\nMESSAGE" to a file in `fs.file.tmpdir shlibs-tls`, and is listed in CHECKS's `jobs` ("HANDLE
  FILE" per line) until `wait` (`proc.wait`, which a trapped signal does not cut short) or `kill`
  (`proc.stop`: TERM, then KILL after 2 s, waited for). The engine is imported on the first `start`, not
  when the file loads (it is large).
- **`extopen`** needs a client that checks the host name itself: with a certificate to check and a
  client that cannot (probed when a connection opens, `s_client -help` for openssl), it returns 3
  rather than open a connection whose host name goes unchecked;
  net.http.requests reports that as an `SSLError` (cmd.curl's 35). `-k` connections are not affected.
- **No option logic here.** net.tls.ext and net.tls.extopen call `ext.tls.exchange`, `ext.tls.exchangebg`
  and `ext.tls.connect` with `-k`, `-C`, `-x` and (one request only) `-s SESSFILE`; `ext.tool.openssl` knows the
  `s_client` options (`-verify 10`, `-verify_return_error`, `-verify_hostname` or `-verify_ip`, `-CAfile`,
  `-proxy`, `-ignore_unexpected_eof`) and probes `s_client -help` once per shell (`__ext_tool_openssl_caps`).
  A client that cannot check the host name gets `-sess_out SESSFILE`; net.tls.ext runs `_hostcheck` on
  the saved session when the file exists.  `ext.tls.connect` returns 1 for that s_client (extopen's status 3).
  In the default client order (`SHLIBS_CFG_ext_tls='openssl gnutls'`, or `setting.set ext.tls ...`), `ext.tls` falls
  through from openssl to `ext.tool.gnutls` when openssl is absent or declines; setting `ext.tls=gnutls` pins gnutls
  for every `ext.tls` call.  gnutls-cli checks the name itself (so it removes SESSFILE without writing one),
  and `-x` uses a local relay from `ext.tcp.forward` (its default order is socat, ncat, python3, changed with
  `SHLIBS_CFG_ext_tcp_forward`).  The error and watchdog patterns accept both clients' messages.
- **`handshakewatch`** (`ext.tls.watch`) looks for `depth=`, `verify return:` or `verify error:` on s_client's stderr,
  or `Certificate type:` / `Handshake was completed` / `Fatal error` in gnutls-cli's log; its process is ended
  with `proc.watchdog.stop`.
- **net.tls.ext's limits** (2026-12): with `-d` or `-c` the client runs in the background of the caller's
  shell (`ext.tls.exchangebg`) and its own pid is what the watchdogs kill: `proc.watchdog.start` for `-d`
  (flag RESPONSE_FILE.err.deadline: status 124), `ext.tls.watch` with RESPONSE_FILE as its DATAFILE for `-c`
  (data in the response is a handshake too; flag RESPONSE_FILE.err.timeout: 125).  Both write the flag before
  they kill and are stopped with SIGKILL.  It used to run a function under `__net_tcp_limited` (now `proc.limit`), whose
  watchdog killed the subshell running it and left the client going (still writing RESPONSE_FILE), and a
  `-c` watcher of its own that wrote its flag after the kill, so a TERM from the caller in between turned a
  connect time-out into "TLS connection failed".

## bash 3.2

`session.bash` and `fetch.bash` are one text for every bash from 3.2: no namerefs, so an array argument
is a name, read and written with `eval` (`eval "_ra_nonce=(\"\${$2[@]}\")"`, `eval "$6=(...)"`),
and the header text is lowered with `str.lower`, not `${text,,}`. The names passed down to lib/crypto
are the caller's own (lib/crypto's locals are prefixed, `_gc_...`, so they cannot hide them), and each
function's working arrays carry its prefix (`_ra_`, `_rd_`, `_tcl_` ...) so that a caller's name never
resolves to one of them. bash 3.2 has the rest: `local -a NAME=(...)`, `+=`, `${a[@]:i:n}`,
`printf -v`, `[[ =~ ]]` with `BASH_REMATCH`, and `read -d '' -n N -u FD` for `net.tcp.recv` (lib/io's
`io.fd.readwords`, up to 256 bytes; `dd | od` above). The
socket is `net.tcp.open.bash`'s 3.2 branch (the first free descriptor from 10). Before bash 4.3 every
lib/crypto `.bash` file declines and its portable default runs, which is the main cost: about 1.2 to
1.4 times bash 5.3 (table below), and a verified fetch on loopback in about 3 s against 2 s.

## POSIX sh

`session.dash` is the protocol code of `session.bash` step for step (same functions, globals and
messages) in POSIX syntax, on the sh files of lib/crypto. `fetch.dash` differs from `fetch.bash` only
in the file comment and `[ $# -ge 5 ]`; `available.dash` checks the connector without importing
anything. There is no socket API: `net.tcp.open.sh` starts `nc`, `ncat` or `socat` through
`net.tcp.tool` and returns a descriptor handle (`rfd wfd helperpid prefix`), which TLS passes to
`net.tcp.close` and to its own writers. A record's header and body are read with `net.tcp.recv`,
whose `recv.dash` never reads past COUNT (`dd bs=K count=1`, repeated on a short read). The engine
used to read with its own `od -An -v -tu1 -N N`, which is not exact on a pipe (`od` buffers through
stdio and drops what it read ahead), so it hung whenever the server's next record was already in the
FIFO; see lib/net/tcp/DESIGN.md. The helpers that pull the read/write fd out of the handle
(`__net_tcp_sh_rfd`, `__net_tcp_sh_wfd`) once passed output names that were locals of
`__net_tcp_sh_parse` under dash, so they set nothing, and TLS parsed the handle itself; the parser's
locals are now `__ntq_*`, both helpers work (checked under dash), and `recv.dash` uses them.
`__net_tls_sendbytes` still parses the handle with its own prefixed locals. `net.tcp.open.sh` can choose descriptors 4 and 5, but `net.http.client.fetch`'s
response parser opens its raw response on 4 and its chunked file on 5 and closes them: after the first
kept request the socket would be gone and every later request would reconnect (two or three
connections where one was expected). `__net_tls_sh_remap` moves either descriptor to a free one from
3, 6, 7, 8 and 9 and returns a new handle, leaving the helper and FIFOs alone. Writing a close_notify
after the peer has closed gives SIGPIPE in dash, so
`__net_tls_sendbytes` writes in a subshell with `trap '' PIPE`. A background verifier closes its
copies of the connection's two descriptors (`__net_tls_detach`, 2026-12) and then every other descriptor
above 2 (`io.fd.closefrom`), so for the seconds a check takes it holds no connection of the parent's
open. It must not call `net.tcp.close`, as bash and zsh do: in sh that is `net.tcp.helper.close -d`,
which ends the helper the parent's connection runs through and removes its FIFOs, and then the next
kept request reconnects (two or three connections where one was expected). That, not a shared
descriptor table, is what broke the parent's connection when the subshell closed: a subshell is a
forked process, and its `exec N<&-` leaves the parent's descriptor open (checked under dash). The
detach used to close nothing, on that mistaken reading.

`data.array.local` arrays are global in sh, so every working array has a function prefix
(`_to_`, `_ra_`, `_te_`, `_tf_`, ...); no caller's variable can be overwritten. Byte arrays are
`data.array.*` proxies throughout, each element read with `data.array.get`: no native arrays,
`[[ ]]`, C-style `for`, `printf -v`, `$'...'`, `${a[@]}`, `${s:i:n}`, `BASH_REMATCH`, hex in `[ ]`
or arithmetic expression variables. The TLS_DEBUG timings use `date +%s` (sh has no `SECONDS`).

Measured under `test/run.sh -v -s dash net.tls` (Apple silicon, test servers on loopback, test files
in parallel, so the figures include some contention): `net.tls.open` 3.7 s, `net.tls.fetch` insecure
14.2 s, `net.tls.exchange` of a 160-byte response 0.50 s, `net.tls.verify -s` 4.1 s. The test
budgets for sh are set from those figures; the rest of the protocol and all error strings are the
same as in the other shells.

## ksh93

ksh93 runs the POSIX client, `session.dash`, through `session.ksh` (`shlibs.base dash`), on lib/crypto's ksh
files (exact below 2^53: lib/crypto/DESIGN.md, "ksh"). Its transport is not sh's connector helper but its
own `/dev/tcp` (lib/net/tcp/*.ksh), one descriptor from 10 up as in bash, so `session.ksh` replaces the
three functions that take a helper handle apart: `__net_tls_sendbytes` writes in a forked subshell that
a closed peer's SIGPIPE ends (as `net/tcp/write.ksh`: with the trap, ksh93 reports the failed write as success), `__net_tls_sh_remap`
keeps the descriptor (it is never 4 or 5), and `__net_tls_detach` closes the descriptor after forcing
the fork of a subshell it is called from (a virtual subshell's close is the parent's). `available.ksh`
is 0, as in bash. A ksh93 subshell takes a closed descriptor from 10 up for its own output, so the
detach test there checks that nothing reaches the connection rather than that a write fails.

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
  (`"'"${^chars}`) takes about 10 ms (see lib/net/tcp/DESIGN.md). bash had the same loop with no size
  limit: 2.6 s per 16 KB record on macOS, about 15 ms since `net.tcp.recv` reads through lib/io
  (IO.md 4.4).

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

Tests: `test/unit/net/tls` (an `openssl s_server -tls1_3` from `test/support/certs.sh` for `net.tls.fetch`, whose tests in `fetch.test.sh` run only with `test/run.sh -D`, and
`test/support/http_server.py --tls` for keep-alive, with `/conns` counting connections; `verify.test.sh`
also runs a P-384 leaf (scheme 1283) and an RSA chain (2052, PKCS#1 chain signatures) from
`make_more_certs`; bash, bash3, zsh and sh (`pure_crypto`, which needs a connector for sh); several
minutes). The earlier status-2 checks for sh were replaced by the real API tests: a bad-argument
check, starting closed, `no open TLS connection`, and a verify without a session give the same
status and `TLS_ERROR` in every shell. `test/unit/net/http/client/verify.test.sh` and
`test/unit/net/http/requests/request.test.sh` run their shell-engine cases under sh as well.
