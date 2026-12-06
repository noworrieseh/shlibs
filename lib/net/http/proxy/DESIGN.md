<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/proxy: choosing a proxy

| function | meaning |
|---|---|
| `net.http.proxy.pick [-a] SCHEME HOST PROXY TRUSTENV OUTVAR` | the proxy, as host:port, or empty |

PROXY when it is set, else (TRUSTENV 1) `$http_proxy`/`$https_proxy`, then `$all_proxy`, and their upper-case
names. `$no_proxy` entries (`name`, `.name`, `*.name`, `*`; ports ignored) apply to the environment's proxies
only, as in requests; `-a` makes them apply to PROXY too, as curl's NO_PROXY does (net.http.client). Only
`http://` proxies without credentials (status 1 otherwise); no scheme means http, no port 80.

Tests: `test/unit/net/http/proxy`.
