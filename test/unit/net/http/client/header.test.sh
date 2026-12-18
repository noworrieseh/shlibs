# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.header
# import: data.array

test_no_response_yet() { data.array.clear HTTP_HEADERS; assert_rc 1 "net.http.client.header Content-Type v"; }
test_bad_arguments() { assert_rc 2 "net.http.client.header"; assert_rc 2 "net.http.client.header a 'bad name'"; }
test_lookup() { data.array.declare HTTP_HEADERS 2>/dev/null; data.array.clear HTTP_HEADERS; data.array.append HTTP_HEADERS "HTTP/1.1 200 OK" "Content-Type:  text/html " "X-A: 1" "x-a: 2"; net.http.client.header CONTENT-TYPE v; assert_eq text/html "$v"; net.http.client.header x-a v; assert_eq 1 "$v"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.clear HTTP_HEADERS; data.array.append HTTP_HEADERS "HTTP/1.1 200 OK" "A: 1" "B: 2" "Content-Type: x"
    case $TEST_SHELL in
        dash|bash3) _budget=2500 _n=200 ;;   # about 500 us: str.lower in shell code per header (no ${x,,})
        *) _budget=1000 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "net.http.client.header content-type v"
}
