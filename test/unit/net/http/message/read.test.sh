# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.message.read
# import: data.map
# import: io.fd

crlf() { # each line of TEXT ended by CRLF
    local l
    while IFS= read -r l; do printf '%s\r\n' "$l"; done <<EOT
$1
EOT
}
rd() { # METHOD FILE: read the response in FILE into R and body
    data.map.global R 2>/dev/null || data.map.clear R
    io.fd.open fd r "$2"
    net.http.message.read "$fd" "$1" R body err; rc=$?
    IFS= read -r rest <&"$fd"
    io.fd.close "$fd"
    return "$rc"
}
g() { data.map.get R "$1" v; }

test_content_length_then_the_next_response() {
    { crlf 'HTTP/1.1 200 OK
Content-Length: 5
X-A: 1
'; printf 'helloNEXT\n'; } >in
    rd GET in; assert_eq 0 $? "$err"
    g status_code; assert_eq 200 "$v"; g reason; assert_eq OK "$v"; g version; assert_eq HTTP/1.1 "$v"
    g status_line; assert_eq 'HTTP/1.1 200 OK' "$v"
    g headers; assert_contains "$v" 'X-A: 1'; g size; assert_eq 5 "$v"; g keep; assert_eq 1 "$v"
    assert_eq hello "$(cat body)"
    assert_eq NEXT "$rest" "not read past the body"
}
test_chunked_and_interim() {
    { crlf 'HTTP/1.1 100 Continue

HTTP/1.1 200 OK
Transfer-Encoding: chunked
Connection: close

3
abc
2
de
0
'; crlf ''; } >in
    rd GET in; assert_eq 0 $? "$err"
    assert_eq abcde "$(cat body)"; g keep; assert_eq 0 "$v" "Connection: close"
}
test_no_body_statuses() {
    crlf 'HTTP/1.1 304 Not Modified
Content-Length: 99
' >in
    rd GET in; assert_eq 0 $?; g size; assert_eq 0 "$v"
    crlf 'HTTP/1.1 200 OK
Content-Length: 5
' >in
    rd HEAD in; assert_eq 0 $?; g size; assert_eq 0 "$v" "HEAD"
}
test_errors() {
    printf 'nonsense\n' >in; rd GET in; assert_eq 1 $?; assert_contains "$err" 'malformed response'
    crlf 'HTTP/1.1 200 OK
Content-Length: 9
' >in; printf 'short' >>in; rd GET in; assert_eq 1 $?; assert_contains "$err" 'length mismatch'
    crlf 'HTTP/1.1 200 OK
Transfer-Encoding: chunked

zz
' >in; rd GET in; assert_eq 1 $?; assert_eq 'malformed chunked response' "$err"
    : >in; rd GET in; assert_eq 1 $?; g got; assert_eq 0 "$v" "nothing came"
    crlf 'HTTP/1.1 101 Switching
' >in; rd GET in; assert_eq 'HTTP protocol upgrades are not supported' "$err"
}
test_bad() { data.map.global R; assert_rc 2 'net.http.message.read 0 GET R'; assert_rc 2 "net.http.message.read 0 GET R b 'bad name'"; }

test_perf() {
    crlf 'HTTP/1.1 200 OK
Content-Length: 5
' >in; printf 'hello' >>in
    case $TEST_SHELL in dash) _budget=40000 ;; bash3) _budget=15000 ;; *) _budget=5000 ;; esac   # sh: a dd for the body
    assert_perf "$_budget" 20 'rd GET in' 'a small response from a file'
}
