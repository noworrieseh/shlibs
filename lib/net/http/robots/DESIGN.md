<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/robots: robots.txt (RFC 9309)

| function | meaning |
|---|---|
| `net.http.robots.parse FILE AGENT ARRAY` | the robots.txt rules for AGENT (its group, else `*`), as `A/path` / `D/path` elements of the data.array ARRAY |
| `net.http.robots.allow ARRAY PATH` | status 0 when those rules allow PATH (longest match, Allow wins ties, `*` and `$`) |

- The group is picked by the agent's product token (case-insensitive), else the `*` group.
- Callers: both crawlers (`net.http.client.crawl` and `net.http.requests.crawl`), which fetch robots.txt
  first and check each URL's path before it is fetched.

Tests: `test/unit/net/http/robots`.
