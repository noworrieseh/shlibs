# lib/net/http: HTTP/1.1 client

An HTTP/1.1 client in shell code over lib/net/tcp, from bashcurl's `bash_http.sh`. One file per function,
for every shell: the transport is `net.tcp.exchange` (http), and for https the shell TLS engine in
lib/net/tls (`-T shell`, the default where it can run) or `net.tls.openssl` (`-T openssl`). `cmd.curl`
and `cmd.wget` (lib/cmd) are built on it.

| function | meaning |
|---|---|
| `net.http.fetch [OPTIONS] URL` | one request (and its redirects with `-L`); results in `HTTP_*` |
| `net.http.get URL [OUTVAR]` | the body as text, redirects followed; status 1 for HTTP 400+ |
| `net.http.header NAME [OUTVAR]` | a response header of the last fetch (any case; the first of several) |
| `net.http.parseurl URL MAPVAR` | split a URL into a map: scheme, host, port, path, hosthdr |
| `net.http.parseparts URL SCHEME HOST PORT PATH HOSTHDR` | the same parts into five caller-named variables; used by `fetch`, `crawl`, `resolve`, `parseurl` and `cmd.wget` (which had called a private copy) |
| `net.http.resolve LOCATION BASEURL [OUTVAR]` | the URL a Location header or a link points to (RFC 3986: `..` and `.` removed, `?query`, `#fragment`) |
| `net.http.date EPOCH [OUTVAR]` | EPOCH as an HTTP date (`Sun, 06 Nov 1994 08:49:37 GMT`), for `If-Modified-Since` |
| `net.http.robots FILE AGENT ARRAY` | the robots.txt rules for AGENT (its group, else `*`), as `A/path` / `D/path` elements |
| `net.http.robotsallow ARRAY PATH` | status 0 when those rules allow PATH (RFC 9309: longest match, Allow wins ties, `*` and `$`) |
| `net.http.parsedate STRING [OUTVAR]` | an HTTP date in any of its three forms (IMF-fixdate, RFC 850, asctime) as epoch seconds |
| `net.http.cleanup` | remove the last body file |
| `net.http.verify` | wait for the background certificate checks of `net.http.fetch -K`; status 0 when all passed |
| `net.http.close` | close the connection `net.http.fetch -K` kept |
| `net.http.crawl [OPTIONS] URL [-- FETCH_OPTION...]` | fetch URL and what it links to on the same host, recursively, into `DIR/host/path` (wget `-r`); see below |

`net.http.fetch` options: `-X METHOD`, `-H HEADER` (repeatable), `-d DATA`, `-f FILE`, `-u USER:PASS`,
`-A AGENT`, `-L`, `-M MAXREDIRS`, `-k`, `-C CAFILE`, `-x PROXY`, `-c CONNECT_SECONDS`, `-m MAX_SECONDS`,
`-b COOKIES|FILE`, `-j JARFILE`, `-T shell|openssl`, `-K` (keep the connection: the shell engine over https), `-v`.

Results, kept until the next call: `HTTP_STATUS`, `HTTP_URL` (after redirects), `HTTP_HEADERS` (array:
status line, then header lines), `HTTP_ALLHEADERS` (every response's, each followed by an empty
element, as `curl -D` writes), `HTTP_BODY` (path of the decoded body file), `HTTP_SIZE`, `HTTP_ERROR`.

Status: 0 a response arrived, whatever its HTTP status; 1 none did (`HTTP_ERROR`); 2 bad option.

## Decisions

- **The body is a file**, not a variable: variables cannot hold NUL bytes, and bodies can be large.
  The caller removes it with `net.http.cleanup` (each fetch also cleans up the previous one).
- **Response parsing** reads the header lines with `read` from a descriptor and copies the rest with
  `cmd.cat`; chunked bodies are decoded with `dd`, which copies exact byte counts.
- **Redirects** (301, 302, 303, 307, 308, at most `-M`) repeat the same request, method and body
  included, as bashcurl did (curl turns a 303 into GET; this does not). Basic credentials (`-u`),
  and `Authorization` and `Cookie` headers given with `-H`, are only sent to the original scheme, host
  and port. One deadline (`-m`) covers the whole chain.
- **Proxies** come from `-x`, else `$http_proxy`/`$https_proxy`/`$all_proxy` (and upper-case forms), with
  `$no_proxy` exceptions. http goes through as absolute-form requests; https uses CONNECT (openssl
  `-proxy`). The proxy's URL is parsed with the same parser, so the request URL is saved and re-parsed.
- **Cookies**: `-b` takes `name=value; ...` or a Netscape file; `-j` writes the cookies the server set
  (host-only, path, secure and expiry are kept) in Netscape format.
- **The TLS engine.** `-T shell` is lib/net/tls; it has no system trust store, so without `-C` or `-k` it
  trusts the bundle `net.tls.cabundle` finds (`$SSL_CERT_FILE`, then the usual system paths), and it does
  not support `-x`, `-c` or `-m`, because lib/net/tls has no time limits; a verified fetch of example.com
  takes about 5.6 s (lib/net/tls/DESIGN.md). `-T openssl` is `openssl s_client` (lib/net/tcp/DESIGN.md, "Which openssl") with the system's trust
  store. With no `-T`, each https request picks: the shell engine when `net.tls.available` (bash, 3.2
  included, zsh and dash/sh with a TCP connector), no proxy applies, there is no `-c` or `-m`, and a CA
  bundle is given, found or not needed (`-k`); openssl otherwise. In sh that means the shell engine by
  default for a plain fetch with a connector, and openssl for a time limit or a proxy. An explicit
  `-T shell` that cannot do the request fails and says why.

Tests: `test/unit/net/http` (the server in `test/support/http_server.py`; the https tests need openssl
for the server). These run under sh too, including the shell-engine cases when a connector is installed;
openssl is the other transport. The `sh` performance budgets are in the tests' `case $TEST_SHELL`
branches.

- **Keep-alive is for the bash engine** (`-K`): its handshake costs about 0.5 to 1.7 s and its
  certificate check up to about 4 s (lib/net/tls/DESIGN.md), against milliseconds for openssl, and a
  request on a kept connection tens of milliseconds. The kept connection is keyed by host, port, CA and
  `-k`; it is replaced when the server answers `Connection: close`, and once, for a method other
  than POST or PATCH, when the server closed it while it was idle. Each new connection's certificate
  is checked in the background (`HTTP_UNVERIFIED=1` until `net.http.verify`); a connection whose chain
  matches one already being checked against the same CA bundle only has its CertificateVerify
  signature checked. The list of checked chains lasts as long as the shell, so it is keyed by CA
  bundle and chain: a chain that passed with one `-C` is checked in full again with another.
  openssl and plain http still send `Connection: close` (one `s_client` or `/dev/tcp` per request).

## Crawling (`net.http.crawl`, for `wget -r` and `--mirror`)

`net.http.crawl [OPTIONS] URL [-- FETCH_OPTION...]`: `-l DEPTH` (default 5, 0 no limit), `-N`, `-p` (no
parent), `-n` (no host directory), `-c N` (cut directories), `-P DIR`, `-R` (no robots.txt), `-A AGENT`,
`-v LABEL`. Counts in `HTTP_CRAWL_SAVED`, `HTTP_CRAWL_KEPT`, `HTTP_CRAWL_ERRORS`, `HTTP_CRAWL_FAILED`, and the
failures' reasons (each its `HTTP_ERROR`) in the array `HTTP_CRAWL_FAILURES`, so a caller can tell them
apart (`cmd.wget` turns them into wget's statuses).

- **wget's layout**: `DIR/host[:port]/path`, `index.html` for a path ending in `/`, the query kept in the
  file name (`a.html?v=1`), robots.txt saved beside the pages. Checked against wget 1.2x on the same site.
- **Breadth first, each URL once**: a queue of URLs and depths, and a map of the URLs queued. Links are
  resolved with `net.http.resolve` (dot segments removed), fragments dropped; only the start URL's scheme,
  host and port are followed. Links come from `html.links`, read from pages served as `text/html`.
- **Redirects are links**: the crawler fetches without `-L`, and queues a 3xx Location at the same depth,
  so a redirect to another host is not followed and nothing is saved under the wrong name.
- **`-N` is one request**: If-Modified-Since from the local file's mtime; 304 keeps the file. A saved
  file gets the Last-Modified time (`fs.file.setmtime`). A kept HTML file (by its name: `.html`, `.htm`) is
  read for links from the local copy, so an update still walks the whole tree; wget 1.2x does not, and
  stops at the first 304 page.
- **One connection with the shell engine**: every fetch uses `-K`; files that arrive while the certificate
  check is pending go to `DIR/.shlibs-crawl.PID` and are moved into place after `net.http.verify` passes
  (all dropped, and the crawl failed, when it does not). The crawl tests' site, over loopback with
  a P-256 test CA: about 2 s for the whole crawl, check included.
- **robots.txt** (RFC 9309) is fetched first and obeyed unless `-R`: `net.http.robots` picks the group for
  the agent's product token (or `*`), `net.http.robotsallow` checks each URL's path before it is fetched.
- **Not done**: other hosts (`-H`, `-D`), accept and reject lists (`-A`/`-R` in wget), link rewriting
  (`-k`), page requisites beyond what `-r` follows (`-p`), `srcset` and CSS `url()` links, percent-decoding
  of file names, and the renaming wget does when a file is where a directory must go.
