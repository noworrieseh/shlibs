# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.url.parts

test_parts() {
    net.http.url.parts 'HTTP://Example.com:8080/a/b?q=1#frag' s h p pp_path hh
    assert_eq http "$s"; assert_eq Example.com "$h"; assert_eq 8080 "$p"
    assert_eq '/a/b?q=1' "$pp_path"; assert_eq Example.com:8080 "$hh"
}
test_defaults() {
    net.http.url.parts https://example.com s h p pp_path hh
    assert_eq 443 "$p"; assert_eq / "$pp_path"; assert_eq example.com "$hh"
    net.http.url.parts http://h:80/x s h p pp_path hh; assert_eq h "$hh"
}
test_invalid() {
    assert_rc 1 "net.http.url.parts 'not a url' s h p pp_path hh"
    assert_rc 1 "net.http.url.parts ftp://example.com/ s h p pp_path hh"
    net.http.url.parts ftp://x/ s h p pp_path hh; assert_eq 'unsupported scheme: ftp' "$HTTP_ERROR"
    s=stale h=stale p=stale pp_path=stale hh=stale
    net.http.url.parts ftp://x/ s h p pp_path hh || :
    assert_eq '' "$s"; assert_eq '' "$hh"
}
test_bad_arguments() {
    assert_rc 2 "net.http.url.parts http://x/ s h p path"
    assert_rc 2 "net.http.url.parts http://x/ s h p path 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3) _budget=5000 _n=50 ;;   # about 900 us in bash 3.2
        dash) _budget=25000 _n=20 ;;   # about 4.5 ms: str.rematch runs sed
        *) _budget=1500 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "net.http.url.parts http://example.com:8080/a s h p pp_path hh"
}
