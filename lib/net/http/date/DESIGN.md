<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/date: HTTP dates

| function | meaning |
|---|---|
| `net.http.date.format EPOCH [OUTVAR]` | EPOCH as an HTTP date (`Sun, 06 Nov 1994 08:49:37 GMT`), for `If-Modified-Since` |
| `net.http.date.parse STRING [OUTVAR]` | an HTTP date in any of its three forms (IMF-fixdate, RFC 850, asctime) as epoch seconds |

- `format` always writes RFC 9110's IMF-fixdate, in English and GMT, from `time.partsutc` (no `date`
  process); `parse` reads all three forms RFC 9110 allows a recipient to accept, through `time.epochutc`.
- Callers: both crawlers and `cmd.wget` (`-N`, Last-Modified), net.http.requests (cookie `Expires`).

Tests: `test/unit/net/http/date`.
