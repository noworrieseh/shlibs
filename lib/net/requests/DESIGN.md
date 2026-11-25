# lib/net/requests: an HTTP/1.1 client designed after Python's requests

An experiment: lib/net/http again, shaped like [requests](https://requests.readthedocs.io/) rather than
curl. The difference that matters is the **session**: it keeps its connections open between requests
(HTTP/1.1 keep-alive), in every shell and over every transport, so a script that makes many requests to
a host pays for one connect, and one TLS handshake. lib/net/http is unchanged and nothing uses this yet.

```sh
shlibs.import net.requests data.map.get json

net.requests.session S -H 'Accept: application/json' -a user:pass
net.requests.get -s S -p 'q=shell' https://api.example.com/search r || { data.map.get r error; exit 1; }
net.requests.raiseforstatus r || { data.map.get r error; exit 1; }
net.requests.json r found || { data.map.get r error; exit 1; }     # the body as a json document
json.value found '.items[0].name' first
json.new item; json.set -s item .name "$first"
net.requests.post -s S -j item https://api.example.com/items r      # the same connection; -j takes a document or JSON text
net.requests.close S
```

| function | requests | meaning |
|---|---|---|
| `net.requests.session NAME [OPTIONS]` | `Session()`, `s.headers` ... | make a session, or change one (its connections and cookies stay) |
| `net.requests.close SESSION` | `s.close()` | close its connections, remove its maps |
| `net.requests.request METHOD [OPTIONS] URL RESPVAR` | `requests.request` / `s.request` | one request and its redirects; the response in the map RESPVAR |
| `net.requests.get` `post` `put` `patch` `delete` `head` `options` `[OPTIONS] URL RESPVAR` | `requests.get` ... | `request` with the method filled in |
| `net.requests.text RESP [OUTVAR]` | `r.text` | the body as text (NUL bytes lost) |
| `net.requests.json RESP DOC` | `r.json()` | the body read into the json document DOC (lib/json); a body that is not JSON (an empty one included) is status 2, with `error_type` JSONDecodeError and json.read's message in `error` |
| `net.requests.header RESP NAME [OUTVAR]` | `r.headers[NAME]` | a header, any case; several joined with `, ` |
| `net.requests.ok RESP` | `r.ok` | status 0 below 400 |
| `net.requests.raiseforstatus RESP` | `r.raise_for_status()` | status 1 for 4xx/5xx, with requests' message in `error` |
| `net.requests.save RESP FILE` | `iter_content` into a file | the body's bytes in FILE |
| `net.requests.release RESP` | `r.close()` | remove the body file and the map |
| `net.requests.cookie SESSION NAME [OUTVAR]` | `s.cookies.get(NAME)` | a cookie from the jar |

Request options (`request` and every verb): `-s SESSION`, `-p PARAMS`, `-H HEADER` (repeatable),
`-d DATA`, `-j JSON` (a json document or reference, written as compact JSON, or JSON text), `-f FILE`, `-a USER:PASS`, `-t SECONDS`, `-k`, `-C CAFILE`, `-x PROXY`,
`-b COOKIES`, `-R`/`-L` (allow_redirects), `-o FILE`. Session options: `-H`, `-a`, `-k`/`-K`, `-C`, `-x`,
`-t`, `-M MAXREDIRS`, `-E shell|openssl`, `-n`/`-N` (trust_env), `-b`. PARAMS, DATA, HEADER, PROXY and COOKIES
take either text or the name of a data.map map, as requests takes a string or a dict. The full lists are
in the header comments of `request` and `session`.

The response is a data.map map: `status_code`, `reason`, `version`, `ok`, `url`, `headers` (the header
lines), `body` (a file), `size`, `elapsed`, `history`, `request_method`, and `error`/`error_type` when the
request failed. `error_type` is the name of the exception requests would raise (`ConnectionError`,
`Timeout`, `SSLError`, `TooManyRedirects`, `InvalidURL`, `InvalidProxyURL`, `OSError`; `HTTPError` from
`raiseforstatus`). Status 0 when a response arrived, whatever its code; 1 when none did; 2 usage.

## Files

| file | what |
|---|---|
| `session` `close` `request` `get` ... `cookie` | the public functions: option parsing and the accessors |
| `_core` | sessions, `__net_requests_main` (options, URL, headers, body, redirects) and `__net_requests_exchange` (one request on a kept connection, reconnecting once when the kept one turns out to be gone) |
| `_conn` | the connections (below), HTTP/1.1 response framing (`__net_requests_recv`), the time-limit watchdog |
| `_readn`, `_readn.bash`, `_readn.zsh` | exact reads, `__net_requests_readn FD COUNT FILE`: `dd` (sh), `read -n` up to 4 KB and `dd` above (bash), `read -k` (zsh) |
| `_cookies` | the session's cookie jar |
| `_util` | header maps, `name=value` pairs from a map or text, proxies, map keys one per line |
| `_fd`, `_fd.bash`, `_fd.zsh`, `_fd.sh` | descriptors the shell picks, and "would a read block" (`read -t 0`, `zselect`); sh uses the first free descriptor in 3..9 |
| `save`, `save.sh` | write a response body to a file; sh maps a failed redirection to status 1 |

Internal files (`_name`) are imported like modules and their functions are called by their `__` names.
The `zselect` result array in `_fd.zsh` is a `data.array` array; `zselect` still writes into it as a
native builtin target. The default `_fd` probes descriptors 10..255; `_fd.sh` uses 3..9 because dash's
`exec` does not accept a descriptor above 9, and runs each probe in a subshell because a failed
redirection on a compound command would otherwise end the script. `save.sh` puts the `cmd.cat` copy in
a subshell with stderr redirected first and returns the documented status 1 when the destination
cannot be created; dash reports such a redirection failure as 2. Measured under dash with
`test/run.sh -v -s sh net.requests.save net.requests.get`: `save.sh` 2.3 ms/call (budget 10 ms) and
a GET on a kept connection 19.5 ms/call (budget 250 ms).

## Connections

A connection is one of four kinds, chosen per request, and kept in the session's map under
`conn:KIND|HOST|PORT|PROXY[|VERIFY]` until the server says `Connection: close` (or HTTP/1.0 without
keep-alive, or a body that ends with the connection), a read or write fails, or the session is closed.

| kind | for | how |
|---|---|---|
| `tcp` | http, no time limit, every shell | `net.tcp.open`: `/dev/tcp` in bash (3.2 included), `ztcp` in zsh, a two-FIFO handle in sh |
| `nc` | http with a time limit in every shell | `net.tcp.tool`'s program (`nc`, `ncat` or `socat`, the setting `net.tcp.tool`) between two FIFOs |
| `openssl` | https with `-E openssl`, or by default when `tls` cannot do the request | `openssl s_client -quiet` between two FIFOs; the certificate is checked by openssl at connect |
| `tls` | https with `-E shell`, and by default where it can (bash or zsh, no proxy, no time limit, a CA bundle given, found by `net.tls.cabundle` or not needed) | lib/net/tls, the shell TLS engine: one connection for the whole shell; its certificate is checked once, before the first request |

- **Why a helper process between FIFOs.** One `openssl s_client` per connection (lib/net/http starts one
  per request) and `nc` where the shell has no sockets. The library writes requests into one FIFO and
  reads responses from the other, as it would a socket. The helper opens `in` then `out`, and each open
  waits for the other side, so the library opens them in the same order.
- **FIFO slots.** A connection's files are `DIR/SESSION.SLOT.in`, `.out`, `.err` and `.timedout`, in the
  library's directory. A closed connection gives its slot back to the session (`_free` in its map) and
  the next connection takes it, so `mkfifo` runs once per slot and nothing is removed until the script
  exits; a request without a session always gets slot 0 of the same temporary session name, so a loop
  of them reuses one pair. Reuse is safe because closing waits for the supervisor, which on TERM waits
  for its command: nothing holds the FIFOs when the next helper opens them. A session must not be
  used from two processes at once (it never could: they would share a socket too).
- **Helpers end with the script.** Neither `nc` nor `s_client -quiet` (which implies `-ign_eof`) exits
  when its input ends while the server keeps the connection alive, and the flags that would make them
  differ between netcats (`-N`, `-c`, `-q`). So each helper runs under a small `sh` supervisor
  (`__net_requests_conn_helper`, `$!` is its pid) that ends it on TERM (close, the watchdog), when it ends
  by itself, or when the script's pid is gone (checked every 2 s, a `sleep` each time): a script that
  exits without `net.requests.close` leaves nothing running for more than about 2 s.
- **A sh `tcp` connection is a handle.** The sh `net.tcp.open` returns `RFD WFD PID PREFIX` instead of
   one socket descriptor. `_conn` stores it as `tcp RFD WFD PID PREFIX`: the existing record already has
   exactly those fields, so writes use WFD, reads use RFD, time limits and slot reuse use PREFIX, and
   close passes the whole handle to `net.tcp.close` when PID is nonzero. To keep PREFIX as the session's
   slot, `_conn` calls `__net_tcp_sh_open_at` (the sh opener's reusable core) where it exists; elsewhere
   it calls the public `net.tcp.open`. The `nc` helper is still used when a time limit is requested.
- **File names without cmd.mktemp.** The library's directory is made once per process with a random
  name and mode 700, so names inside it need not be random: a response's body is `body.RESPVAR`
  (reused, and emptied, by the next request into the same map), the shell TLS engine's files are
  `tls.req` and `tls.raw`. `cmd.mktemp` cost 4 to 5 ms a call. The one caveat: a background job and
  its parent that make requests into response maps of the same name share the body file.
- **Reading a response without reading past it** is what makes a second request possible. Status line
  and headers come from `read` (bash and zsh read a pipe or socket a byte at a time); a
  `Content-Length` body or a chunk, exactly that many bytes, comes from `__net_requests_readn`:
  - sh: `dd bs=N count=1`, one read of at most the bytes still wanted, repeated until all have come
    (counted from dd's report): a subshell and a process each, 3 to 5 ms.
  - bash: `read -r -d '' -n LEFT` in the C locale, which stops after LEFT bytes or at a NUL (written
    back): no process, but about 1.3 us a byte (one system call each), so above 4096 bytes the `dd` loop
    is cheaper and is used.
  - zsh: `read -k N`, which keeps NULs and reads in bulk: faster than `dd` at every size measured, 64 KB
    at a time.

  lib/net/http reads everything until the server closes and splits it afterwards; that cannot work on a
  kept connection.
- **Is the kept connection still there?** Before reusing one, `__net_requests_conn_alive` asks whether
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
  limits (lib/net/tls): a request with one uses openssl by default.
- **Writes** run in a subshell that ignores SIGPIPE, so writing to a connection the peer closed fails
  instead of ending the script.
- **zsh subshells and `exit`.** A zsh subshell that ends with `exit` runs the script's `zshexit` hooks,
  and fs.file.cleanup's removes the files registered by the parent (see Bugs found). The library has no
  `exit` in a subshell, and the watchdog `exec`s `sh`.

## Decisions

- **The response is a map, the body a file.** A map is what the shells share that comes closest to a
  Response object, and every field is `data.map.get r NAME`; accessors exist where requests has a method
  or a mapping (`text`, `header`, `ok`, `raiseforstatus`). Bodies stay in files because variables cannot
  hold NUL bytes. They live in one directory per process, removed at exit (fs.file.cleanup); a response
  map that is reused for the next request reuses its body file (the same name, emptied), so a loop does not fill /tmp.
- **No session, no reuse**: `net.requests.get URL r` makes a session, uses it and closes it, as
  `requests.get` does. Reuse is what `-s` is for.
- **Sessions are three global maps** (`NAME`, `NAME__hdr`, `NAME__ck`); nothing else is global except
  `__net_requests_tls_owner`, which mirrors lib/net/tls's own single connection: it says which session's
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
  directory), Secure, Max-Age and Expires (net.http.parsedate). Map keys cannot hold white space
  (data.map.keys' contract), so a cookie whose name or path has some is not stored.
- **Proxies**: `-x` or `$http_proxy`/`$https_proxy`/`$all_proxy` (and upper case) unless `$no_proxy` matches,
  as requests' `trust_env`. http goes through as absolute-form requests on a kept connection to the proxy;
  https through `openssl -proxy` (CONNECT). Only `http://` proxies.
- **What lib/net/http does that is reused**: `net.http.parseurl`, `net.http.resolve` (redirects) and
  `net.http.parsedate` (cookie expiry), and lib/net/tcp's `__net_tcp_*` time helpers.
- **JSON responses**: `net.requests.json` reads the body file with `json.read`; json.read logs its
  message (`log.error`, so `SHLIBS_LOG` decides whether it shows), and `json.lasterror` gives it to
  become `error`, with `error_type` JSONDecodeError, requests' exception for `r.json()`.
- **Not done**: multipart uploads (`files=`), decompression,
  streaming a body while it arrives, client certificates, HTTP/2, and proxies with credentials.

## Costs

Milliseconds per GET of a small page from a local test server, 20 in a row, on the owner's Mac (Apple
silicon); net.http.fetch for comparison:

| | bash 5.3 | zsh | bash 3.2 | sh |
|---|---|---|---|---|
| http: net.http.fetch | 17 | 18 | 36 | 53 |
| http: net.requests.get, no session | 8 | 10 | 35 | 67 |
| http: net.requests.get -s, kept connection | 7 | 5 | 28 | 37 |
| https (openssl): net.http.fetch | 32 | 32 | 33 | 40 |
| https: net.requests.get, no session | 29 | 28 | 54 | 70 |
| https: net.requests.get -s, kept connection | 7 | 5 | 28 | 42 |

Before the changes below, a kept-connection request cost 16 ms in bash 5 and 13 ms in zsh, and a request
without a session over https 52 ms in bash 5. What went: `cmd.mktemp` for each body (4 to 5 ms), the
`dd` for each body read in bash and zsh (3 to 5 ms; `_readn`), and per connection a `mkdir`, an `rm -rf`
and the `mkfifo` (FIFO slots). In bash 3.2 and sh most of what is left is the portable map and, in sh,
the `dd` per body; there a request without a session over https still costs more than net.http
(starting the `openssl` helper, its supervisor and the FIFOs, against one `s_client` run). The first
request on a connection adds the connect: nothing to speak of for `tcp`, a few milliseconds for the
`nc` or `openssl` helper (plus openssl's handshake), and with the shell engine its handshake and the
certificate check (about 2 s, then about 50 ms a request on the kept connection; lib/net/tls/DESIGN.md).

## Tests

`test/unit/net/requests`, against `test/support/requests_server.py` (test/support/http_server.py's handler
with keep-alive for plain HTTP too, and the paths these tests need), started by `test/support/requests.sh`.
The tests skip without python3; the https ones need openssl, and the shell engine ones bash or zsh. The
accessor tests use a canned response map (`_canned.sh`), `net.requests.json`'s included; `-j` with a
document and a reference is checked against `/echo` in `request.test.sh`. `/conns` (connections the server accepted)
shows the reuse. All the tests run under `sh` too: plain HTTP uses the `nc` helper (socket opens are
status 2 there) and https uses openssl. The `sh` files above are covered by the same tests; their
`test_perf` budgets have a `sh` branch where the portable map or `dd` is slower.

## Bugs found in other libraries (not changed here)

- `fs.file.cleanup` in zsh: a subshell that ends with `exit` runs the zshexit hook and removes the
  parent's registered paths (`( exit 0 )` is enough). Recording `$ZSH_SUBSHELL` when the hook is added and
  returning early from `__fs_file_cleanup_run` when it differs would fix it.
- `data.map.keys NAME OUTVAR` gives three shapes: newline-separated (the default), space-separated (bash
  4.3+), an array (zsh). Its contract (iterate over the unquoted OUTVAR) holds for all three, but the
  header comment says "one per line". `__net_requests_keys` turns any of them into lines.
