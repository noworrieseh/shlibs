# lib/http: HTTP/1.1 client

An HTTP/1.1 client in shell code over lib/net, from bashcurl's `bash_http.sh`. One file per function,
for every shell: the transport is `net.exchange` (http) or `net.tlsexchange` (https, openssl), or the
pure-bash TLS engine in lib/tls with `-T bash`. `cmd.curl` and `cmd.wget` (lib/cmd) are built on it.

| function | meaning |
|---|---|
| `http.fetch [OPTIONS] URL` | one request (and its redirects with `-L`); results in `HTTP_*` |
| `http.get URL [OUTVAR]` | the body as text, redirects followed; status 1 for HTTP 400+ |
| `http.header NAME [OUTVAR]` | a response header of the last fetch (any case; the first of several) |
| `http.parseurl URL MAPVAR` | split a URL into a map: scheme, host, port, path, hosthdr |
| `http.resolve LOCATION BASEURL [OUTVAR]` | the URL a Location header points to |
| `http.cleanup` | remove the last body file |

`http.fetch` options: `-X METHOD`, `-H HEADER` (repeatable), `-d DATA`, `-f FILE`, `-u USER:PASS`,
`-A AGENT`, `-L`, `-M MAXREDIRS`, `-k`, `-C CAFILE`, `-x PROXY`, `-c CONNECT_SECONDS`, `-m MAX_SECONDS`,
`-b COOKIES|FILE`, `-j JARFILE`, `-T openssl|bash`, `-v`.

Results, kept until the next call: `HTTP_STATUS`, `HTTP_URL` (after redirects), `HTTP_HEADERS` (array:
status line, then header lines), `HTTP_ALLHEADERS` (every response's, each followed by an empty
element, as `curl -D` writes), `HTTP_BODY` (path of the decoded body file), `HTTP_SIZE`, `HTTP_ERROR`.

Status: 0 a response arrived, whatever its HTTP status; 1 none did (`HTTP_ERROR`); 2 bad option.

## Decisions

- **The body is a file**, not a variable: variables cannot hold NUL bytes, and bodies can be large.
  The caller removes it with `http.cleanup` (each fetch also cleans up the previous one).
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
- **`-T bash`** needs `-C` or `-k` (it has no system trust store) and does not support `-x`, `-c` or `-m`,
  because lib/tls has no time limits; a verified fetch takes about 45 s.

Tests: `test/unit/http` (the server in `test/support/http_server.py`; the https tests need openssl).
