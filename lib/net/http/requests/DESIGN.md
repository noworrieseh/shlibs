<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/requests: an HTTP/1.1 client designed after Python's requests

An experiment: net.http.client again, shaped like [requests](https://requests.readthedocs.io/) rather than
curl. The difference that matters is the **session**: it keeps its connections open between requests
(HTTP/1.1 keep-alive), in every shell and over every transport, so a script that makes many requests to
a host pays for one connect, and one TLS handshake. net.http.client (now deprecated, lib/deprecated/net/http/client) is unchanged; cmd.curl and cmd.wget use this one.

```sh
shlibs.import net.http.requests data.map.get json

net.http.requests.session S -H 'Accept: application/json' -a user:pass
data.map.local o
data.map.set o session S
data.map.set o params 'q=shell'
net.http.requests.get https://api.example.com/search o r || { data.map.get r error; exit 1; }
net.http.requests.raiseforstatus r || { data.map.get r error; exit 1; }
net.http.requests.json r found || { data.map.get r error; exit 1; }     # the body as a json document
json.value found '.items[0].name' first
json.new item; json.set -s item .name "$first"
data.map.clear o; data.map.set o session S; data.map.set o json item
net.http.requests.post https://api.example.com/items o r      # the same connection; json takes a document or JSON text
net.http.requests.close S
```

| function | requests | meaning |
|---|---|---|
| `net.http.requests.session NAME [OPTIONS]` | `Session()`, `s.headers` ... | make a session, or change one (its connections and cookies stay) |
| `net.http.requests.close SESSION` | `s.close()` | close its connections, remove its maps |
| `net.http.requests.request METHOD URL OPTIONS RESPVAR` | `requests.request` / `s.request` | one request and its redirects, its keyword arguments in the map OPTIONS (or `''`); the response in the map RESPVAR |
| `net.http.requests.get` `post` `put` `patch` `delete` `head` `options` `URL OPTIONS RESPVAR` | `requests.get` ... | `request` with the method filled in |
| `net.http.requests.text RESP [OUTVAR]` | `r.text` | the body as text (NUL bytes lost) |
| `net.http.requests.json RESP DOC` | `r.json()` | the body read into the json document DOC (lib/json); a body that is not JSON (an empty one included) is status 2, with `error_type` JSONDecodeError and json.read's message in `error` |
| `net.http.requests.header RESP NAME [OUTVAR]` | `r.headers[NAME]` | a header, any case; several joined with `, ` |
| `net.http.requests.ok RESP` | `r.ok` | status 0 below 400 |
| `net.http.requests.raiseforstatus RESP` | `r.raise_for_status()` | status 1 for 4xx/5xx, with requests' message in `error` |
| `net.http.requests.save RESP FILE` | `iter_content` into a file | the body's bytes in FILE |
| `net.http.requests.release RESP` | `r.close()` | remove the body file and the map |
| `net.http.requests.cookie SESSION NAME [OUTVAR]` | `s.cookies.get(NAME)` | a cookie from the jar |
| `net.http.requests.loadcookies SESSION FILE` | `MozillaCookieJar.load` | add a Netscape cookie file (curl `-b FILE`) to the jar |
| `net.http.requests.savecookies SESSION FILE` | `MozillaCookieJar.save` | write the jar as a Netscape cookie file (curl `-c`) |
| `net.http.requests.verify SESSION` | (none) | wait for the background certificate checks of `-B`; status 1 when one failed |
| `net.http.requests.crawl [OPTIONS] URL RESULT [-- SESSION_OPTION...]` | (none: wget `-r`) | fetch URL and what it links to on the same host into `DIR/host/path`; counts in the map RESULT |

**Request options are a map** (`request` and every verb), as requests takes keyword arguments: OPTIONS
is the name of a data.map map, or `''` for none, and a key that is not in it is requests' None (the
session's setting, or the default). The keys: `session`, `params`, `headers` (a map's name or
"Name: value" lines), `data`, `json`, `data_file`, `auth`, `cookies`, `timeout`, `connect_timeout`,
`verify` (`true`, `false` or a CA bundle file), `proxy`, `allow_redirects`, and over the session's
`max_redirects`, `trust_env` and `engine`; plus `output` and `trace`. The full list is in the header
comment of `request`. There is no flag form: one option vocabulary, which commands (cmd.curl) map their
own options onto. A key requests does not know is `TypeError`, as an unexpected keyword argument is;
a value it refuses (a timeout that is not a number, a header value with a line break, a method with
whitespace, an unknown engine) is status 2 with `error_type` (`ValueError`, `InvalidHeader`) and
`error`, before anything is sent. With `verify` true and `trust_env`, `$REQUESTS_CA_BUNDLE` or
`$CURL_CA_BUNDLE` is the CA bundle, as in requests; a bundle that cannot be read fails only when an
https request needs it (`OSError`, cause `cafile`). Session options are still flags: `-H`, `-a`,
`-k`/`-K`, `-C`, `-x`, `-t`, `-c`, `-M MAXREDIRS`, `-E shell|ext`, `-n`/`-N` (trust_env), `-b`
(also a Netscape cookie file), `-j FILE` (the jar kept in a cookie file), `-B` (certificate checks in
the background), `-v`/`-V` (the header comment of `session`). PARAMS, DATA, HEADERS, PROXY and COOKIES
take either text or the name of a data.map map, as requests takes a string or a dict.

The response is a data.map map: `status_code`, `reason`, `version`, `ok`, `url`, `headers` (the header
lines), `allheaders` (every response's status line and header lines, redirects included, each block ended
by an empty line: what `curl -D` writes), `body` (a file), `size`, `elapsed`, `history`, `request_method`,
`unverified` (1 while a `-B` certificate check is pending), and `error`/`error_type`/`error_cause` when
the request failed. `error_type` is the name of the exception requests would raise (`ConnectionError`,
`Timeout`, `ConnectTimeout`, `SSLError`, `TooManyRedirects`, `InvalidURL`, `InvalidSchema` (a scheme
other than http and https), `InvalidProxyURL`, `OSError`; `InvalidHeader`, `ValueError`, `TypeError`
for a refused option; `HTTPError` from `raiseforstatus`). `error_cause` is the finer reason one
exception covers, which requests does not split and a caller such as curl needs (its 6 and 7, 35 and
60): `resolve`, `connect`, `empty`, `recv`, `unavailable` for `ConnectionError`; `handshake`,
`verify` for `SSLError`; `cafile` for `OSError`. `unavailable` is a shell
that cannot run the engine or find a TCP tool. `resolve` is known only where something says so
(the external client's message): the shell's own sockets (bash `/dev/tcp`, zsh `ztcp`) fail the same way for a name
that does not resolve and a refused connection, so both are `connect` there. Status 0 when a response
arrived, whatever its code; 1 when none did; 2 for a refused option or value.

## Files

| file | what |
|---|---|
| `session` `close` `request` `get` ... `cookie` `loadcookies` `savecookies` `verify` | the public functions: option parsing and the accessors |
| `_core` | sessions, `__net_http_requests_main` (options, URL, headers, body, redirects) and `__net_http_requests_exchange` (one request on a kept connection, reconnecting once when the kept one turns out to be gone) |
| `_conn` | the four kinds of connection (below), on net.tcp and net.tls |
| `_util` | the response map's type check, byte lengths, the `-v` trace, a session's proxies |
| `crawl` | `net.http.crawl` with a session as its fetcher |
| `save`, `save.dash` | write a response body to a file; sh maps a failed redirection to status 1 |

What is not requests-specific lives in shared packages, which net.http.client uses too: the response
reader (`net.http.message.read`) and the request head (`net.http.message.head`), header maps
(`net.http.header`), query and form encoding (`net.http.url.pairs`), the cookie jar and cookie files
(`net.http.cookie`: a session's jar is `SESSION__ck`), redirect rules (`net.http.redirect`, requests'
set), the proxy choice (`net.http.proxy.pick`), the background
certificate checks and the chain cache (`net.tls.check`, on the session's `SESSION__tls`), kept external-client
connections (`net.tls.extopen`) and their connect limit (`net.tls.handshakewatch`), exact reads
(`net.tcp.recvfile`), writes that survive a closed peer (`net.tcp.write`), helper connections between
FIFOs (`net.tcp.helper`), time-limit watchdogs (`proc.watchdog`), descriptors (`io.fd`) and the
process's private directory (`fs.file.tmpdir shlibs-requests`). Their DESIGN.md files say how each works
in each shell; this one says how requests puts them together.

Internal files (`_name`) are imported like modules and their functions are called by their `__` names.
`save.dash` puts the `fs.file.copyout` copy in a subshell with stderr redirected first and returns the documented
status 1 when the destination cannot be created; dash reports such a redirection failure as 2. Measured
under dash with `test/run.sh -v -s dash net.http.requests.save net.http.requests.get`: `save.dash` 2.3 ms/call
(budget 10 ms) and a GET on a kept connection 19.5 ms/call (budget 250 ms).

## Connections

A connection is one of four kinds, chosen per request, and kept in the session's map under
`conn:KIND|HOST|PORT|PROXY[|VERIFY]` until the server says `Connection: close` (or HTTP/1.0 without
keep-alive, or a body that ends with the connection), a read or write fails, or the session is closed.

| kind | for | how |
|---|---|---|
| `tcp` | http, no time limit, every shell | `net.tcp.open`: `/dev/tcp` in bash (3.2 included), `ztcp` in zsh, a two-FIFO handle in sh |
| `nc` | http with a time limit in every shell | `net.tcp.tool`'s program (`nc`, `ncat` or `socat`, the setting `net.tcp.tool`) between two FIFOs |
| `ext` | https with `-E ext` (`engine ext`): the engine with time limits | `ext.tls` with an external client between two FIFOs; the client checks the certificate at connect; a CONNECT proxy is passed to it |
| `tls` | https by default (`-E shell`, `engine shell`; bash, zsh, sh and ksh; no time limit: such a request is refused, ValueError; a CA bundle given, found by `net.tls.cabundle` or not needed) | lib/net/tls, the shell TLS engine: one connection for the whole shell; a proxy is a CONNECT the engine makes itself (`net.tls.open`'s PROXY); its certificate is checked once per connection, before the first request or, with `-B`, in the background |

- **Why a helper process between FIFOs.** One external TLS client per connection (net.http.client starts one
  per request) and `nc` where the shell has no sockets, run by `net.tcp.helper.open` (its DESIGN: the
  supervisor that ends the helper with the script, the order the FIFOs are opened in).
- **FIFO slots.** A connection's files are `DIR/SESSION.SLOT.in`, `.out`, `.err`, `.timedout` and `.connto`, in
  the library's directory (`fs.file.tmpdir shlibs-requests`). A closed connection gives its slot back to the session (`_free` in its map) and
  the next connection takes it, so `mkfifo` runs once per slot and nothing is removed until the script
  exits; a request without a session always gets slot 0 of the same temporary session name, so a loop
  of them reuses one pair. Reuse is safe because closing waits for the supervisor, which on TERM waits
  for its command: nothing holds the FIFOs when the next helper opens them. A session must not be
  used from two processes at once (it never could: they would share a socket too).
- **Helpers end with the script**: net.tcp.helper's supervisor checks every 2 s that the script is alive,
  so a script that exits without `net.http.requests.close` leaves nothing running for more than about 2 s.
- **A sh `tcp` connection is a handle.** The sh `net.tcp.open` returns a net.tcp.helper handle,
  `RFD WFD PID PREFIX`, made in the session's slot with `-p` (so `_free`'s slot numbers come from it);
  `_conn` stores it as `tcp RFD WFD PID PREFIX` and closes it with `net.tcp.close` (which removes the
  slot's FIFOs; the next connection makes them again). Its connect is checked when it opens
  (`net.tcp.helper.open -c`), unlike the `nc` kind's.
- **File names without fs.file.mktemp.** The library's directory is made once per process with a random
  name and mode 700, so names inside it need not be random: a response's body is `body.RESPVAR`
  (reused, and emptied, by the next request into the same map), the shell TLS engine's files are
  `tls.req` and `tls.raw`. `cmd.mktemp` cost 4 to 5 ms a call then; its core, now `fs.file.mktemp`, about 2 ms. The one caveat: a background job and
  its parent that make requests into response maps of the same name share the body file.
- **Reading a response without reading past it** is what makes a second request possible:
  `net.http.message.read`, whose exact body reads are `net.tcp.recvfile` (`dd` in sh, `read -n` up to 4 KB
  in bash, `read -k` in zsh; lib/net/tcp/DESIGN.md). net.http.client now reads its saved responses with it too.
- **Is the kept connection still there?** Before reusing one, `__net_http_requests_conn_alive` (net.tcp.helper.alive, io.fd.ready) asks whether
  its helper is alive and whether a read would not block while it is idle (the peer closed it, or sent
  what nobody asked for): `read -t 0` in bash 4.1+, `zselect` in zsh. bash 3.2 and sh cannot tell; there,
  and when a server closes it at the moment the request goes out, a request that gets no byte of reply
  on a reused connection is sent once more on a new one, for the idempotent methods only (GET, HEAD,
  OPTIONS, PUT, DELETE, TRACE), as urllib3 does with a dropped pooled connection. A POST then fails with
  ConnectionError.
- **Time limits** (`-t`) cover the whole request, each redirect separately (requests' timeout is per
  socket operation). A shell's own `read` on a socket cannot be interrupted portably, so a request with a
  time limit goes through `net.tcp.tool`'s program, and a watchdog kills the helper when the time is up; the reads end, the
  flag file it leaves says Timeout, and the connection is dropped. The shell TLS engine has no time
  limits (lib/net/tls): an https request with one needs `engine ext`; on the default engine it is
  refused (ValueError), never moved to ext.
- **Where the shell engine does not run** (`net.tls.available` is 1: dash without nc, ncat or socat),
  a new session's engine is ext, so https works there with the defaults; an explicit `-E shell` still
  fails (ConnectionError, "not available in this shell").
- **The connect time limit** (`-c`, requests' connect timeout) also needs a process, so it rules out the
  shell's own sockets and the shell TLS engine, as `-t` does. For `nc` connections it is `net.tcp.tool -c`:
  `nc -w` and `ncat -w` (whole seconds, rounded up) or socat's `connect-timeout=`; a new connection that
  gives nothing back after at least that long is a ConnectTimeout. The BSD and GNU `nc` also close a
  connection idle for that long (net.tcp.tool's header), so a slow server needs a generous `-c` there.
  An external TLS client has no limit of its own: a watchdog looks at its stderr when the time is up, and
  without a sign of a handshake (a `depth=`, `verify return:` or `verify error:` line, what
  net.tls.ext watches for) it kills the helper and leaves `PREFIX.connto`: ConnectTimeout.
- **Certificate checks of the shell TLS engine** take seconds in shell code (lib/net/tls/DESIGN.md).
  Each session keeps the chains it has checked (`_chains`, "|CA|CHAIN|" per chain: a chain counts as
  checked only against the same CA bundle), and a new connection with a known chain only has its
  CertificateVerify signature checked (`__net_tls_verify -s`). With `-B` the check of a new connection
  runs in a background subshell (`__net_tls_detach` first, so it leaves the connection alone), as
  net.http.client's `-K` does: the responses that arrive meanwhile have `unverified=1`, and
  `net.http.requests.verify` waits for the checks (`_vjobs`: "PID FILE" per check), closes the
  connection and forgets the chains when one failed. `net.http.requests.close` kills checks still running.
  ksh93, bash 3.2 and the `dash` target run the connection's certificate check in the background while
  the first request is exchanged, then wait before returning the response. Their pure-shell checks can
  take long enough for a server to close an idle connection; this overlap keeps the connection active
  without exposing a response before verification. Dash also retries the exact `failed writing Finished
  record` handshake failure with the external TLS engine when available. The shell handshake has not
  sent HTTP bytes at that point. Modern bash and zsh keep the synchronous check, which is fast enough
  there.
- **Tracing** (`-v`): `> ` and the method and URL, then the request's lines; `< ` and the response's status
  line and headers; `* ` for a new connection, a redirect and a reconnect, all on stderr.
- **Writes** run in a subshell that ignores SIGPIPE, so writing to a connection the peer closed fails
  instead of ending the script.
- **zsh subshells and `exit`.** A zsh subshell that ends with `exit` runs the script's `zshexit` hooks,
  and fs.file.cleanup's removes the files registered by the parent (see Bugs found). The library has no
  `exit` in a subshell, and the watchdog `exec`s `dash`.

## Decisions

- **The response is a map, the body a file.** A map is what the shells share that comes closest to a
  Response object, and every field is `data.map.get r NAME`; accessors exist where requests has a method
  or a mapping (`text`, `header`, `ok`, `raiseforstatus`). Bodies stay in files because variables cannot
  hold NUL bytes. They live in one directory per process, removed at exit (fs.file.cleanup); a response
  map that is reused for the next request reuses its body file (the same name, emptied), so a loop does not fill /tmp.
- **No session, no reuse**: `net.http.requests.get URL '' r` makes a session, uses it and closes it, as
  `requests.get` does. Reuse is what `-s` is for.
- **Sessions are three global maps** (`NAME`, `NAME__hdr`, `NAME__ck`); nothing else is global except
  `__net_http_requests_tls_owner`, which mirrors lib/net/tls's own single connection: it says which session's
  connection that is, so another session never sends on it (it reconnects instead).
- **Headers** are a map keyed by the lower-case name, so `-H 'accept: x'` replaces the session's `Accept`;
  `-H 'Name:'` removes one (requests' `None`). Defaults: `User-Agent: shlibs-requests/1.0`, `Accept: */*`,
  `Connection: keep-alive`. No `Accept-Encoding`: nothing here would decompress.
- **Bodies, as requests builds them**: `-d MAP` is form-encoded with that Content-Type; `-d TEXT` is sent
  as it is with none; `-j` sets `application/json`, and `-j DOC` (a json document or reference,
  `json.isdoc`) is written with `json.dump` as compact JSON, as requests serializes `json=`, while
  `-j TEXT` is sent as it is; POST, PUT and PATCH without a body send
  `Content-Length: 0`.
- **Redirects, as requests follows them**: up to 30 (`-M`); 303 turns any method but HEAD into GET, 301
  and 302 turn POST into GET, and then the body is dropped; 307 and 308 keep both. `Authorization` is not
  sent to another host (`-a` included). HEAD does not follow redirects unless `-L`. The redirect's body is
  read anyway, so the connection stays usable.
- **Cookies**: Set-Cookie with Domain (refused when the host is not in it), Path (default: the request's
  directory), Secure, Max-Age and Expires (net.http.date.parse). A cookie whose name or path has
  white space is refused: it is not a token or a usable path in a key.
- **Map walks**: session `-b MAP`, request options and header validation use
  `data.map.iter`/`data.map.next`, so keys and values reach the loop intact and a cursor left by an early
  return is freed.
- **Cookie files** are the Netscape format curl, wget and MozillaCookieJar share (seven tab-separated
  fields; `#HttpOnly_` lines are cookies). Loading skips expired cookies and lines that cannot be keys;
  saving writes beside the file and renames it, keeps session cookies (expiry 0, as curl does), writes
  a cookie that matches subdomains with a leading dot, and leaves out cookies set for every host
  (session `-b`: they have no domain). `-j FILE` saves after every response with a Set-Cookie header, as
  net.http.client's `-j` did, so the file is current even when the script stops early.
- **Crawling** (`crawl`): net.http.crawl's walk (wget's layout, breadth first, redirects queued as
  links, `-N` with If-Modified-Since, robots.txt through net.http.robots) on a session: `-s SESSION`, or
  one of its own made with `-B` and the SESSION_OPTIONs, closed at the end. Every request is a GET with
  `-R`. A 2xx response with `unverified=1` is written to `DIR/.shlibs-crawl.PID` and moved into place after
  `net.http.requests.verify` passes (all dropped when it fails). The results go into a map the caller
  made (counts `saved`, `kept`, `errors`, `failed`, and `failures`, one per line), not into globals as
  net.http.client.crawl's `HTTP_CRAWL_*`. robots.txt is read for `-A`'s agent, else the session's
  User-Agent.
- **Proxies**: `-x` or `$http_proxy`/`$https_proxy`/`$all_proxy` (and upper case) unless `$no_proxy` matches,
  as requests' `trust_env`. http goes through as absolute-form requests on a kept connection to the proxy.
  https CONNECT is passed to `ext.tls` with that engine, and made by the engine itself with the shell
  engine (`net.tls.open`'s PROXY argument: a CONNECT on the connection to the proxy, then the handshake
  inside the tunnel, with the real host as the TLS server name; lib/net/tls/DESIGN.md, "Through an HTTP
  proxy"). Until that change the shell engine used a local `ext.tcp.forward` relay (socat, ncat or
  python3) started per connection; nothing but the shell is needed now. Only `http://` proxies.
- **What is shared with net.http.client** (the client-neutral parts of lib/net/http): `net.http.url.parse`, `net.http.url.resolve` (redirects) and
  `net.http.date.parse` (cookie expiry), and lib/net/tcp's `__net_tcp_*` time helpers.
- **JSON responses**: `net.http.requests.json` reads the body file with `json.read`; json.read logs its
  message (`log.error`, so `SHLIBS_LOG` decides whether it shows), and `json.lasterror` gives it to
  become `error`, with `error_type` JSONDecodeError, requests' exception for `r.json()`.
- **Not done**: multipart uploads (`files=`), decompression,
  streaming a body while it arrives, client certificates, HTTP/2, and proxies with credentials.

## Costs

Milliseconds per GET of a small page from a local test server, 20 in a row, on the owner's Mac (Apple
silicon); net.http.client.fetch for comparison:

| | bash 5.3 | zsh | bash 3.2 | sh |
|---|---|---|---|---|
| http: net.http.client.fetch | 17 | 18 | 36 | 53 |
| http: net.http.requests.get, no session | 8 | 10 | 35 | 67 |
| http: net.http.requests.get with a session, kept connection | 7 | 5 | 28 | 37 |
| https (ext): net.http.client.fetch | 32 | 32 | 33 | 40 |
| https: net.http.requests.get, no session | 29 | 28 | 54 | 70 |
| https: net.http.requests.get with a session, kept connection | 7 | 5 | 28 | 42 |

Before the changes below, a kept-connection request cost 16 ms in bash 5 and 13 ms in zsh, and a request
without a session over https 52 ms in bash 5. What went: `cmd.mktemp` for each body (4 to 5 ms), the
`dd` for each body read in bash and zsh (3 to 5 ms; `_readn`), and per connection a `mkdir`, an `rm -rf`
and the `mkfifo` (FIFO slots). In bash 3.2 and sh most of what is left is the portable map and, in sh,
the `dd` per body; there a request without a session over https still costs more than net.http.client
(starting the `ext` helper, its supervisor and the FIFOs, against one external client run). The first
request on a connection adds the connect: nothing to speak of for `tcp`, a few milliseconds for the
`nc` or `ext` helper (plus the client's handshake), and with the shell engine its handshake and the
certificate check (about 2 s, then about 50 ms a request on the kept connection; lib/net/tls/DESIGN.md).

## Tests

`test/unit/net/http/requests`, against `test/support/requests_server.py` (test/support/http_server.py's handler
with keep-alive for plain HTTP too, and the paths these tests need), started by `test/support/requests.sh`.
The tests skip without python3; the https ones need openssl, and the shell engine ones bash (3.2
included), zsh or sh with a TCP connector. The accessor tests use a canned response map (`_canned.sh`),
`net.http.requests.json`'s included; `-j` with a document and a reference is checked against `/echo` in
`request.test.sh`. `/conns` (connections the server accepted) shows the reuse. `crawl.test.sh` uses
test/support/http_server.py's `/site/` tree, as net.http.client's crawl tests do; its shell-engine cases and
`verify.test.sh`'s explicit background-check cases run in every shell (a full certificate check in shell
code takes seconds, which is no reason to skip it; the crawl ones need openssl to make their certificates
and skip without it). The ksh, bash 3.2 and `dash` requests paths also exercise background
verification automatically. `cmd.curl`'s dash tests also force the pre-request Finished-record error
and check that the external-engine retry returns a verified local response.
`request.test.sh`'s connect time limit over ext uses net_fixture.py's
`stall` (accepts, never answers); its HTTPS proxy tests use that fixture's `connect_proxy` mode and check
one TLS connection through the tunnel, and that a proxy that cannot be reached fails with a
`ConnectionError` naming the proxy instead of moving to ext. All the tests run under `dash` too: plain HTTP uses the `nc`
helper (socket opens are status 2 there). The `dash` files above are covered by the same tests; their
`test_perf` budgets have a `dash` branch where the portable map or `dd` is slower.

## Bugs found in other libraries (not changed here)

- `fs.file.cleanup` in zsh: a subshell that ends with `exit` runs the zshexit hook and removes the
  parent's registered paths (`( exit 0 )` is enough). Recording `$ZSH_SUBSHELL` when the hook is added and
  returning early from `__fs_file_cleanup_run` when it differs would fix it.
