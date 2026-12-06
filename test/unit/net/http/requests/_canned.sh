# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# (not a test) canned: a response map r as net.http.requests makes it, without a server
canned() { # STATUS REASON [HEADERS] [BODY]
    data.map.global r 2>/dev/null || data.map.clear r
    data.map.set r _type response
    data.map.set r status_code "$1"
    data.map.set r reason "$2"
    data.map.set r url http://example.test/x
    data.map.set r headers "${3:-}"
    data.map.set r ok 0
    [ "$1" -ge 400 ] || data.map.set r ok 1
    printf '%s' "${4:-}" >canned.body
    data.map.set r body "$TEST_DIR/canned.body"
    data.map.set r _tmpbody 1
}
