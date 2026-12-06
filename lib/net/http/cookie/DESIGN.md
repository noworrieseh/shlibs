<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/cookie: cookies (RFC 6265) and Netscape cookie files

| function | meaning |
|---|---|
| `net.http.cookie.store JAR HOST PATH HEADERS` | store what a response's Set-Cookie lines set |
| `net.http.cookie.header JAR HOST PATH SCHEME OUTVAR` | the Cookie header value for a request |
| `net.http.cookie.set JAR NAME VALUE` | a cookie for every host (requests' `cookies=`, curl `-b name=value`) |
| `net.http.cookie.get JAR NAME [OUTVAR]` | a cookie's value (any domain and path) |
| `net.http.cookie.load JAR FILE` / `save JAR FILE` | Netscape cookie files (curl `-b FILE` / `-c`, MozillaCookieJar) |

A jar is a data.map map the caller made. Key `DOMAIN;PATH;NAME` (none of the three can hold a `;`; a cookie
whose name or path has white space is refused), value `VALUE<tab>SECURE<tab>EXPIRES<tab>HOSTONLY`:
SECURE and HOSTONLY 0 or 1, EXPIRES epoch seconds (0 for a session cookie). An empty DOMAIN matches every host.
net.http.requests keeps one per session (`SESSION__ck`); net.http.client makes one per fetch from its `-b`
file and `-j` jar.

- **What is stored**: Domain (refused when the host is not in it; without it the cookie is host-only),
  Path (default: the request's directory), Secure, Max-Age and Expires (`net.http.date.parse`); an expired
  cookie or `Max-Age=0` removes it. net.http.client used to accept any Domain and ignored Expires.
- **What is sent**: the domain (host-only or with subdomains), the path as a prefix ending at a `/`,
  Secure ones over https only; expired cookies are removed as they are met.
- **Files**: seven tab-separated fields (domain, TRUE when subdomains match, path, TRUE for Secure, expiry,
  name, value); `#HttpOnly_` lines are cookies. Saving writes beside the file and renames it, keeps
  session cookies (expiry 0, as curl does), writes a leading dot for a domain cookie, and leaves out
  cookies with no domain.
- **Iteration**: `header`, `get` and `save` walk a jar with `data.map.iter`/`data.map.next`. `header`
  deletes expired cookies while that cursor is open: a key deleted before its turn is skipped, and a
  key added during the walk is not visited.

Tests: `test/unit/net/http/cookie`.
