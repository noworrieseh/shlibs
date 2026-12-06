<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/redirect: following redirects

| function | meaning |
|---|---|
| `net.http.redirect.method [-c] CODE METHOD OUTVAR` | the method a redirect is followed with; status 1 when CODE is not one |
| `net.http.redirect.credentials [-o] FROMURL TOURL` | status 0 when Authorization may go along |

Two rule sets, so each client keeps its own behaviour from one place: requests' (the default:
`rebuild_method`, 303 to GET but HEAD, 301/302 after POST to GET; credentials to the same host) and curl's
(`-c`: the method and body stay; `-o`: credentials to the same scheme, host and port), which net.http.client
and so cmd.curl follow. When cmd.curl moves to net.http.requests, a request option can pick curl's rules.

Tests: `test/unit/net/http/redirect`.
