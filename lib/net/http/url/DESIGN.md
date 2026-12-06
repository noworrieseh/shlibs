<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/url: http and https URLs

| function | meaning |
|---|---|
| `net.http.url.parse URL MAPVAR` | split a URL into a map: scheme, host, port, path, hosthdr |
| `net.http.url.parts URL SCHEME HOST PORT PATH HOSTHDR` | the same parts into five caller-named variables, for callers that do not want a map |
| `net.http.url.pairs [-e] SOURCE SEPARATOR OUTVAR` | name=value pairs from a map (percent-encoded with `-e`: a query or a form body) or text as it is |
| `net.http.url.resolve LOCATION BASEURL [OUTVAR]` | the URL a Location header or a link points to (RFC 3986: `..` and `.` removed, `?query`, `#fragment`) |

- **Only http and https**: another scheme is status 1. The port defaults to 80 or 443, the path to `/`
  (with the query, without the fragment), and `hosthdr` is the Host header (`host`, plus `:port` when it
  is not the default).
- **Errors go to `HTTP_ERROR`** (`invalid URL: ...`, `unsupported scheme: ...`), as they did when these
  were part of the curl-style client. That global belongs to net.http.client; a caller of its own should
  not depend on it.
- `parse` is `parts` into a map; `resolve` uses both. Callers: net.http.client (`fetch`, `crawl`),
  net.http.requests (redirects), `html.links`, `cmd.wget`.
- `pairs` walks a map with `data.map.iter`/`data.map.next`, so a name with white space, glob characters
  or a line break is encoded as one name instead of being split into lines.

Tests: `test/unit/net/http/url`.
