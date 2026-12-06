<!--
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
-->
# lib/net/http/message: HTTP/1.1 messages

| function | meaning |
|---|---|
| `net.http.message.read FD METHOD RESPMAP BODYFILE [ERRVAR]` | one response from FD, without reading past it |
| `net.http.message.head METHOD TARGET HOST HEADERS OUTVAR` | a request's head: request line, Host, the header lines, the empty line, CRLF each |

`read` is the response reader both clients use: net.http.requests on its kept connections, and
net.http.client on the file its transport saved (it used to split the whole file and decode chunks with
`dd`; now it reads it with this). It sets `status_code`, `reason`, `version`, `status_line`, `headers`,
`size`, `keep` (the connection can carry another request) and `got` (0: nothing came, a dead kept
connection) in a map the caller made.

- **Exactly the message.** The status line and headers come from `read` (bash and zsh read a pipe or socket a
  byte at a time), a Content-Length body or a chunk from `net.tcp.recvfile`, exactly that many bytes; a
  body with neither runs to the end of the stream (`io.fd.copyall`, which may read ahead: nothing comes
  after it) and the connection is not kept.
- **RFC 9112's framing rules**: conflicting Content-Length fields, more than one Transfer-Encoding, one
  that is not chunked, or both are errors; 1xx interim responses are skipped (101 is an error); HEAD,
  204, 205 and 304 have no body.
- **Messages** are the ones net.http.client's tests and callers knew: "malformed response: LINE",
  "malformed chunked response", "response body length mismatch (expected N bytes)", "HTTP protocol
  upgrades are not supported". Bytes after a Content-Length body are left in the stream rather than
  reported (net.http.client used to call a longer body a mismatch).

Tests: `test/unit/net/http/message` (responses from files, no server).
