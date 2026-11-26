# lib/net/http/robots: robots.txt (RFC 9309)

| function | meaning |
|---|---|
| `net.http.robots.parse FILE AGENT ARRAY` | the robots.txt rules for AGENT (its group, else `*`), as `A/path` / `D/path` elements of the data.array ARRAY |
| `net.http.robots.allow ARRAY PATH` | status 0 when those rules allow PATH (longest match, Allow wins ties, `*` and `$`) |

- The group is picked by the agent's product token (case-insensitive), else the `*` group.
- Caller: net.http.client.crawl, which fetches robots.txt first and checks each URL's path before it is
  fetched.

Tests: `test/unit/net/http/robots`.
