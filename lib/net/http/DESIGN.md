<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http: HTTP

The HTTP library: two clients and the parts they share. Nothing here depends on which client is used.

| package | what | design |
|---|---|---|
| `net.http.url` | http and https URLs: split one (`parse`, `parts`), resolve a reference against one (`resolve`), name=value pairs (`pairs`) | `lib/net/http/url/DESIGN.md` |
| `net.http.header` | header lines and header maps (`get`, `set`, `load`, `copy`, `lines`) | `lib/net/http/header/DESIGN.md` |
| `net.http.message` | read a response without reading past it (`read`), write a request's head (`head`) | `lib/net/http/message/DESIGN.md` |
| `net.http.cookie` | a cookie jar and RFC 6265's rules (`store`, `header`, `set`, `get`), Netscape cookie files (`load`, `save`) | `lib/net/http/cookie/DESIGN.md` |
| `net.http.redirect` | the method a redirect is followed with, whether credentials go along; requests' rules and curl's | `lib/net/http/redirect/DESIGN.md` |
| `net.http.proxy` | which proxy a request goes through (`pick`) | `lib/net/http/proxy/DESIGN.md` |
| `net.http.date` | HTTP dates: `format` (epoch seconds to IMF-fixdate), `parse` (any of the three forms to epoch seconds) | `lib/net/http/date/DESIGN.md` |
| `net.http.robots` | robots.txt: `parse` (the rules for a user agent), `allow` (whether they allow a path) | `lib/net/http/robots/DESIGN.md` |
| `net.http.crawl` | wget `-r` for any client: the walk, with a fetcher function making the requests (below) | here |
| `net.http.client` | deprecated: the curl-style client (`fetch`, `get`, `crawl`, results in `HTTP_*`), moved to lib/deprecated; not imported by `shlibs.import net.http` | `lib/deprecated/net/http/client/DESIGN.md` |
| `net.http.requests` | the client designed after Python's requests: sessions that keep their connections, request options and responses as maps; `cmd.curl` and `cmd.wget` use it | `lib/net/http/requests/DESIGN.md` |

Below them, in lib/net/tcp and lib/net/tls: exact reads (`net.tcp.recvfile`), writes that survive a closed
peer (`net.tcp.write`), connections through a helper program between FIFOs (`net.tcp.helper`), time-limit
watchdogs (`net.tcp.watchdog`, `net.tls.handshakewatch`), the default TLS engine (`net.tls.engine`), kept
external TLS client connections (`net.tls.extopen`) and background certificate checks with a chain cache
(`net.tls.check`); in lib/io, descriptors (`io.fd`); and in lib/fs, a private directory per process
(`fs.file.tmpdir`).

`shlibs.import net.http` loads `url`, `date`, `robots` and `client`; `net.http.requests` is imported on
its own (it was a separate library, and loading it costs more).

## Migrating to net.http.requests

net.http.requests is the client shlibs is moving to. The first step was this layout: the client-neutral
helpers that lived beside `net.http.fetch` (`parseurl`, `parseparts`, `resolve`, `date`, `parsedate`,
`robots`, `robotsallow`) became `net.http.url.*`, `net.http.date.*` and `net.http.robots.*`, the curl-style
client became `net.http.client.*`, and `net.requests` became `net.http.requests`. No compatibility aliases
were kept for the old names.

net.http.requests then got what net.http.client has (every response's headers, cookie files, a connect
time limit, background certificate checks, a `-v` trace, crawling). The
third step took the client-neutral parts out of both clients into the packages above, so the two clients
are now option parsing, their results (`HTTP_*` globals or response maps) and their connection handling
on top of one implementation of the protocol: one response reader, one cookie jar, one set of redirect
and proxy rules (with a flag for curl's), one engine choice, one certificate-check cache, one crawler.

The fourth step moved `cmd.curl` onto net.http.requests, whose request options became a map (requests'
keyword arguments; the flag form is gone) with `error_cause` beside `error_type`, so curl maps the
client's error kinds to its exit statuses instead of reading messages.

The fifth step moved `cmd.wget` onto net.http.requests, crawling through `net.http.requests.crawl`.

The sixth step retired net.http.client to lib/deprecated/net/http/client (lib/deprecated/DESIGN.md): its old
names still import, and its tests run with `test/run.sh -D`.

Still to do: a kept connection whose client cannot check the host name (net.tls.extopen refuses
it when the certificate is checked); `net.http.url.parts` still reports its error through `HTTP_ERROR`.

## Crawling (`net.http.crawl`)

`net.http.crawl [OPTIONS] FETCHER CONTEXT URL RESULT`: wget's `-r`, the same for every client.
net.http.client.crawl and net.http.requests.crawl are it with their fetchers.

- **The fetcher**: `FETCHER get CONTEXT URL HEADERS RESP` makes one GET that does not follow redirects
  (HEADERS: User-Agent, If-Modified-Since) and fills RESP, a map the crawler made: `status_code`, `headers`,
  `body` (a file, read before the next call), `size`, `unverified`, or `error`; `FETCHER verify CONTEXT
  ERRVAR` waits for pending certificate checks. CONTEXT is the client's (a session, an options array).
- **wget's layout**: `DIR/host[:port]/path`, `index.html` for a path ending in `/`, the query kept in the
  file name (`a.html?v=1`), robots.txt saved beside the pages. Checked against wget 1.2x on the same site.
- **Breadth first, each URL once**: a queue of URLs and depths, and a map of the URLs queued. Links are
  resolved with `net.http.url.resolve`, fragments dropped; only the start URL's scheme, host and port are
  followed. Links come from `html.links`, read from pages served as `text/html`. A page reached under two
  URLs (`/` and `../index.html`) is fetched and saved under each, as wget does.
- **Redirects are links**: a 3xx Location is queued at the same depth, so a redirect to another host is not
  followed and nothing is saved under the wrong name.
- **`-N` is one request**: If-Modified-Since from the local file's mtime; 304 keeps the file. A saved file gets
  the Last-Modified time (`fs.file.setmtime`). A kept HTML file (by its name) is read for links from the
  local copy, so an update still walks the whole tree; wget 1.2x does not.
- **Unverified responses wait**: a 2xx response with `unverified` 1 is written to `DIR/.shlibs-crawl.PID`
  and moved into place after FETCHER verify passes (all dropped, and counted as failed, when it does not).
- **robots.txt** (RFC 9309) is fetched first and obeyed unless `-R`, for `-r`'s token (default `-A`'s
  agent, else `shlibs`; net.http.client.crawl passes Wget's, net.http.requests.crawl the session's).
- **Results** go into a map the caller made: `saved`, `kept`, `errors`, `failed`, `failures` (one per line).
- **Not done**: other hosts (`-H`, `-D`), accept and reject lists, link rewriting (`-k`), page requisites
  beyond what `-r` follows, `srcset` and CSS `url()` links, percent-decoding of file names, and the renaming
  wget does when a file is where a directory must go.

Tests: `test/unit/net/http/crawl.test.sh` (a fetcher that serves local files: no server), and the clients'
crawl tests over HTTP and the shell TLS engine.

## Naming

Internal names follow the package: `__net_http_url_parse_*`, `__net_http_date_format_*`,
`__net_http_robots_allow_*`, `__net_http_client_*`, `__net_http_requests_*`; local variables a short prefix
of their own (`__nhhg_` in header.get, `__nhcw_` in crawl). Tests are in
`test/unit/net/http/<package>/<function>.test.sh`; `test/run.sh net.http` runs them all,
`test/run.sh net.http.url` one package.
