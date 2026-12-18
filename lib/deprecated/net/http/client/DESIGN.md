<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/deprecated/net/http/client: the curl-style HTTP/1.1 client (deprecated)

This library moved from `lib/net/http/client` to `lib/deprecated/net/http/client`. Its public names stay
`net.http.client.*`: when `lib/net/http/client` is absent, `shlibs.import` finds these files under
`lib/deprecated`, but `shlibs.import net.http` no longer imports it. New code should use net.http.requests
(lib/net/http/requests/DESIGN.md); the tests at `test/unit/net/http/client` run with `test/run.sh -D`.

An HTTP/1.1 client in shell code over lib/net/tcp, from bashcurl's `bash_http.sh`. One file per function,
for every shell: the transport is `net.tcp.exchange` (http), and for https the shell TLS engine in
lib/net/tls (`-T shell`, the default where it can run) or `net.tls.ext` (`-T ext`). It is the
client shlibs migrated away from: `cmd.curl` and `cmd.wget` (lib/cmd) now use net.http.requests
(lib/net/http/requests). The parts both clients use are in lib/net/http (`net.http.url`,
`net.http.date`, `net.http.robots`; lib/net/http/DESIGN.md).

| function | meaning |
|---|---|
| `net.http.client.fetch [OPTIONS] URL` | one request (and its redirects with `-L`); results in `HTTP_*` |
| `net.http.client.get URL [OUTVAR]` | the body as text, redirects followed; status 1 for HTTP 400+ |
| `net.http.client.header NAME [OUTVAR]` | a response header of the last fetch (any case; the first of several) |
| `net.http.client.cleanup` | remove the last body file |
| `net.http.client.verify` | wait for the background certificate checks of `net.http.client.fetch -K`; status 0 when all passed |
| `net.http.client.close` | close the connection `net.http.client.fetch -K` kept |
| `net.http.client.crawl [OPTIONS] URL [-- FETCH_OPTION...]` | fetch URL and what it links to on the same host, recursively, into `DIR/host/path` (wget `-r`); see below |

`net.http.client.fetch` options: `-X METHOD`, `-H HEADER` (repeatable), `-d DATA`, `-f FILE`, `-u USER:PASS`,
`-A AGENT`, `-L`, `-M MAXREDIRS`, `-k`, `-C CAFILE`, `-x PROXY`, `-c CONNECT_SECONDS`, `-m MAX_SECONDS`,
`-b COOKIES|FILE`, `-j JARFILE`, `-T shell|ext`, `-K` (keep the connection: the shell engine over https), `-v`.

Results, kept until the next call: `HTTP_STATUS`, `HTTP_URL` (after redirects), `HTTP_HEADERS` (array:
status line, then header lines), `HTTP_ALLHEADERS` (every response's, each followed by an empty
element, as `curl -D` writes), `HTTP_BODY` (path of the decoded body file), `HTTP_SIZE`, `HTTP_ERROR`.

Status: 0 a response arrived, whatever its HTTP status; 1 none did (`HTTP_ERROR`); 2 bad option.

## Decisions

- **The body is a file**, not a variable: variables cannot hold NUL bytes, and bodies can be large.
  The caller removes it with `net.http.client.cleanup` (each fetch also cleans up the previous one).
- **Response parsing**: the transport saves the whole response in a file, and `net.http.message.read`
  (the reader net.http.requests uses on its kept connections) reads it: framing rules, chunked bodies,
  1xx responses. `HTTP_HEADERS` is its status line and header lines.
- **Redirects** (301, 302, 303, 307, 308, at most `-M`) repeat the same request, method and body
  included, as bashcurl did (curl turns a 303 into GET; this does not): `net.http.redirect.method -c`.
  Basic credentials (`-u`), and `Authorization` and `Cookie` headers given with `-H`, are only sent to the
  original scheme, host and port (`net.http.redirect.credentials -o`). One deadline (`-m`) covers the
  whole chain.
- **Proxies** come from `net.http.proxy.pick -a`: `-x`, else `$http_proxy`/`$https_proxy`/`$all_proxy`
  (and upper-case forms), with `$no_proxy` exceptions for both, as curl. http goes through as
  absolute-form requests; https uses CONNECT through `ext.tls` with its configured client.
- **Cookies**: a `net.http.cookie` jar for each fetch, loaded from the `-b` Netscape file and the `-j` jar
  (when they exist); `-b name=value; ...` goes to the first host only. The cookies servers set are stored
  by RFC 6265's rules (a Domain the host is not in is refused, Expires is honoured: both new with the
  shared jar) and, with `-j`, the jar is saved after every response that sets one; a `-b` file's cookies
  are saved into it too, as curl does.
- **The TLS engine.** `-T shell` is lib/net/tls; it has no system trust store, so without `-C` or `-k` it
  trusts the bundle `net.tls.cabundle` finds (`$SSL_CERT_FILE`, then the usual system paths), and it does
  not support `-x`, `-c` or `-m`, because lib/net/tls has no time limits; a verified fetch of example.com
  takes about 5.6 s (lib/net/tls/DESIGN.md). `-T ext` is `ext.tls` (lib/ext/DESIGN.md) with the external client's trust
  store. With no `-T`, each https request picks: the shell engine when `net.tls.available` (bash, 3.2
  included, zsh and dash/sh with a TCP connector), no proxy applies, there is no `-c` or `-m`, and a CA
  bundle is given, found or not needed (`-k`); ext otherwise (`net.tls.engine`). In sh that means the shell engine by
  default for a plain fetch with a connector, and ext for a time limit or a proxy. An explicit
  `-T shell` that cannot do the request fails and says why.

Tests: `test/unit/net/http/client` (the server in `test/support/http_server.py`; the https tests need openssl
for the server). These run under sh too, including the shell-engine cases when a connector is installed;
ext is the other transport. The `dash` performance budgets are in the tests' `case $TEST_SHELL`
branches.

- **Keep-alive is for the bash engine** (`-K`): its handshake costs about 0.5 to 1.7 s and its
  certificate check up to about 4 s (lib/net/tls/DESIGN.md), against milliseconds for ext, and a
  request on a kept connection tens of milliseconds. The kept connection is keyed by host, port, CA and
  `-k`; it is replaced when the server answers `Connection: close`, and once, for a method other
  than POST or PATCH, when the server closed it while it was idle. Each new connection's certificate
  is checked in the background (`HTTP_UNVERIFIED=1` until `net.http.client.verify`); a connection whose chain
  matches one already being checked against the same CA bundle only has its CertificateVerify
  signature checked. This is `net.tls.check` with the module's CHECKS map, which lasts as long as the
  shell and is keyed by CA bundle and chain: a chain that passed with one `-C` is checked in full again
  with another.
  ext and plain http still send `Connection: close` (one helper connection or `/dev/tcp` per request).

## Crawling (`net.http.client.crawl`, the older `wget -r` and `--mirror` adapter)

`net.http.client.crawl [OPTIONS] URL [-- FETCH_OPTION...]` is `net.http.crawl` (lib/net/http/DESIGN.md:
the walk, wget's layout, `-N`, robots.txt) with a fetcher that runs `net.http.client.fetch -K` and the
FETCH_OPTIONs, and puts the results in `HTTP_CRAWL_SAVED`, `HTTP_CRAWL_KEPT`, `HTTP_CRAWL_ERRORS`,
`HTTP_CRAWL_FAILED` and the array `HTTP_CRAWL_FAILURES`, which callers can turn into wget's statuses.
robots.txt is read for `-A`'s agent, else Wget's. With the shell engine every fetch uses one connection,
and the files that arrive while its certificate check is pending are moved into place after
`net.http.client.verify` passes. The crawl tests' site, over loopback with a P-256 test CA: about 2 s
for the whole crawl, check included.
