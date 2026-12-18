# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.crawl
# import: fs.file.mtime
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/support/certs.sh"

setup() { net_have_python && http_server; }
teardown() { servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }
files() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | tr '\n' ' '); }

test_mirror_layout() {
    need && return 0
    net.http.client.crawl -l 0 -P out "$(u /site/)"; assert_eq 1 $? "a 404 makes the status 1"
    h=127.0.0.1:$HTTP_PORT
    assert_eq "$h/outside.html $h/robots.txt $h/site/a.html $h/site/a.html?v=1 $h/site/index.html $h/site/pic.png $h/site/sub/deep.html $h/site/sub/deeper.txt $h/site/sub/index.html $h/site/target.html " "$(files out)"
    assert_eq 9 "$HTTP_CRAWL_SAVED"; assert_eq 1 "$HTTP_CRAWL_ERRORS"; assert_eq 0 "$HTTP_CRAWL_FAILED"
    fs.file.mtime "out/$h/site/sub/deeper.txt" m; assert_eq 784111777 "$m" "the Last-Modified time"
    assert_eq "$(printf '\211PNG\r\n\032\n')" "$(head -c 8 "out/$h/site/pic.png")" "binary bodies are kept"
}
test_depth_limit() {
    need && return 0
    net.http.client.crawl -l 1 -n -P out "$(u /site/)"
    assert_eq 'outside.html robots.txt site/a.html site/a.html?v=1 site/index.html site/pic.png site/sub/index.html site/target.html ' "$(files out)" "-n: no host directory"
}
test_no_parent_and_cut_dirs() {
    need && return 0
    net.http.client.crawl -l 0 -p -n -c 1 -P out "$(u /site/)"
    assert_eq 'a.html a.html?v=1 index.html pic.png robots.txt sub/deep.html sub/deeper.txt sub/index.html target.html ' "$(files out)"
}
test_robots_off() {
    need && return 0
    net.http.client.crawl -l 1 -p -n -c 1 -R -P out "$(u /site/)"
    assert_eq 'a.html a.html?v=1 index.html pic.png private/p.html sub/index.html target.html ' "$(files out)"
}
test_timestamping() {
    need && return 0
    net.http.client.crawl -l 0 -p -N -P out "$(u /site/)"
    assert_eq 8 "$HTTP_CRAWL_SAVED"; assert_eq 0 "$HTTP_CRAWL_KEPT"
    net.http.client.crawl -l 0 -p -N -P out "$(u /site/)" 2>err
    assert_eq 0 "$HTTP_CRAWL_SAVED" "nothing changed"
    assert_eq 8 "$HTTP_CRAWL_KEPT" "the local pages are read for links, down to sub/deeper.txt"
    rm "out/127.0.0.1:$HTTP_PORT/site/sub/deeper.txt"
    net.http.client.crawl -l 0 -p -N -P out "$(u /site/)"
    assert_eq 1 "$HTTP_CRAWL_SAVED" "only the missing file"
}
test_messages() {
    need && return 0
    run "net.http.client.crawl -l 1 -p -n -c 1 -v lbl -P out '$(u /site/)'"
    assert_contains "$ERR" "lbl: 'out/index.html' saved ["
    assert_contains "$ERR" "excluded by robots.txt"
    assert_contains "$ERR" "/site/missing.html: ERROR 404"
    assert_contains "$ERR" "/site/go: 302 redirect"
}
test_errors() {
    assert_rc 2 "net.http.client.crawl"
    assert_rc 2 "net.http.client.crawl -x http://h/"
    assert_rc 2 "net.http.client.crawl -l many http://h/"
    assert_rc 2 "net.http.client.crawl nope"
    net.http.client.crawl -R http://127.0.0.1:1/ 2>/dev/null; assert_eq 1 $?; assert_eq 1 "$HTTP_CRAWL_FAILED"
    data.array.length HTTP_CRAWL_FAILURES n; assert_eq 1 "$n"
    data.array.get HTTP_CRAWL_FAILURES 0 r; assert_eq 'failed to connect to 127.0.0.1:1' "$r" "the reason, without the URL"
}

# -T shell: one kept connection, its certificate checked in the background
test_bash_tls_one_connection() {
    [ "$TEST_SHELL" = bash ] && have_openssl || return 0
    make_certs && https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return; }
    net.http.client.crawl -l 0 -p -n -c 1 -P out "https://localhost:$HTTPS_PORT/site/sub/" -- -T shell -C ca.pem
    assert_eq 0 $? "$HTTP_CRAWL_FAILED failed"
    assert_eq 'robots.txt sub/deep.html sub/deeper.txt sub/index.html ' "$(files out)" "moved into place after the check"
    net.http.client.fetch -T shell -k "https://localhost:$HTTPS_PORT/conns"; assert_eq 2 "$(cat "$HTTP_BODY")" "the crawl's connection and this one"
}
test_bash_tls_bad_certificate() {
    [ "$TEST_SHELL" = bash ] && have_openssl || return 0
    make_certs && https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return; }
    run "net.http.client.crawl -l 0 -p -v t -P out 'https://localhost:$HTTPS_PORT/site/sub/' -- -T shell -C other.pem"
    assert_eq 1 "$RC"; assert_contains "$ERR" 'nothing from the connection is saved'
    assert_eq '' "$(files out)" "no file kept"
}

# a chain checked against one CA bundle is not taken as checked against another (the -s shortcut
# is per CA bundle): a good crawl, then the same server with a CA that did not sign it
test_bash_tls_checked_chain_is_per_ca() {
    [ "$TEST_SHELL" = bash ] && have_openssl || return 0
    make_certs && https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return; }
    net.http.client.crawl -l 0 -p -P good "https://localhost:$HTTPS_PORT/site/sub/" -- -T shell -C ca.pem
    assert_eq 0 $? "$HTTP_CRAWL_FAILED failed"
    net.http.client.crawl -l 0 -p -P bad "https://localhost:$HTTPS_PORT/site/sub/" -- -T shell -C other.pem 2>/dev/null
    assert_eq 1 $? "the wrong CA after a good crawl"
    assert_eq '' "$(files bad)" "no file kept"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    # four URLs over the loopback (a connection and a python thread each): about 0.27 s; 0.45 s in
    # bash 3.2 and 0.75 s in sh, where the arrays and http.parse (one awk per URL) are sh code
    case $TEST_SHELL in
        dash) _budget=5000000 ;;
        bash3) _budget=2500000 ;;
        *) _budget=1000000 ;;
    esac
    assert_perf "$_budget" 3 "net.http.client.crawl -l 0 -R -n -P out '$(u /site/sub/)'"
}
