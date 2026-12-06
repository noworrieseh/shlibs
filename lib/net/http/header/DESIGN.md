<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/header: header fields

| function | meaning |
|---|---|
| `net.http.header.get [-f] HEADERS NAME [OUTVAR]` | a field's value in header lines (any case; several joined with ", ", Set-Cookie with newlines; `-f` the first) |
| `net.http.header.set MAP LINE` | put "Name: value" in a header map; "Name:" removes it |
| `net.http.header.load MAP SOURCE` | add lines of text, or a map of name => value |
| `net.http.header.copy SRC DST` | copy a header map |
| `net.http.header.lines [-x NAME]... MAP OUTVAR` | a header map's lines, for `net.http.message.head` |

Two forms: **header lines** (text, one "Name: value" per line, what a response's `headers` holds) and a
**header map** (a data.map map the caller made, keyed by the lower-case name, each value the whole line:
a later line replaces an earlier one of any case, as requests' CaseInsensitiveDict does). Moved out of
net.http.requests' `_util`; net.http.client's `header` reads its `HTTP_HEADERS` through `get -f`.

The carriage return is a constant made when the file loads (`shlibs.printf`), not a `$(printf)` per call.

`load`, `lines` and `copy` walk map sources with `data.map.iter`/`data.map.next` (`copy` uses
`data.map.each`), so a key and its value reach them together and intact. `lines` still writes one line
per field, which cannot carry a line break in a name; `header.set` refuses such names anyway.

Tests: `test/unit/net/http/header`.
