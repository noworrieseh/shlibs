# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
# import: fs.file.mtime
. "$TEST_ROOT/test/support/requests.sh"   # net.sh, certs.sh and the rq_o options helper

setup() { data.map.global R 2>/dev/null || data.map.clear R; net_have_python && http_server; }
teardown() { net.http.requests.close S 2>/dev/null; servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }
files() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | tr '\n' ' '); }
r() { data.map.get R "$1" v; }
NL='
'

test_mirror_layout() {
    need && return 0
    net.http.requests.crawl -l 0 -P out "$(u /site/)" R; assert_eq 1 $? "a 404 makes the status 1"
    h=127.0.0.1:$HTTP_PORT
    assert_eq "$h/outside.html $h/robots.txt $h/site/a.html $h/site/a.html?v=1 $h/site/index.html $h/site/pic.png $h/site/sub/deep.html $h/site/sub/deeper.txt $h/site/sub/index.html $h/site/target.html " "$(files out)"
    r saved; assert_eq 9 "$v"; r errors; assert_eq 1 "$v"; r failed; assert_eq 0 "$v"
    fs.file.mtime "out/$h/site/sub/deeper.txt" m; assert_eq 784111777 "$m" "the Last-Modified time"
    assert_eq "$(printf '\211PNG\r\n\032\n')" "$(head -c 8 "out/$h/site/pic.png")" "binary bodies are kept"
}
test_depth_limit() {
    need && return 0
    net.http.requests.crawl -l 1 -n -P out "$(u /site/)" R
    assert_eq 'outside.html robots.txt site/a.html site/a.html?v=1 site/index.html site/pic.png site/sub/index.html site/target.html ' "$(files out)" "-n: no host directory"
}
test_no_parent_and_cut_dirs() {
    need && return 0
    net.http.requests.crawl -l 0 -p -n -c 1 -P out "$(u /site/)" R
    assert_eq 'a.html a.html?v=1 index.html pic.png robots.txt sub/deep.html sub/deeper.txt sub/index.html target.html ' "$(files out)"
}
test_robots_off() {
    need && return 0
    net.http.requests.crawl -l 1 -p -n -c 1 -R -P out "$(u /site/)" R
    assert_eq 'a.html a.html?v=1 index.html pic.png private/p.html sub/index.html target.html ' "$(files out)"
}
test_timestamping() {
    need && return 0
    net.http.requests.crawl -l 0 -p -N -P out "$(u /site/)" R
    r saved; assert_eq 8 "$v"; r kept; assert_eq 0 "$v"
    net.http.requests.crawl -l 0 -p -N -P out "$(u /site/)" R
    r saved; assert_eq 0 "$v" "nothing changed"
    r kept; assert_eq 8 "$v" "the local pages are read for links, down to sub/deeper.txt"
    rm "out/127.0.0.1:$HTTP_PORT/site/sub/deeper.txt"
    net.http.requests.crawl -l 0 -p -N -P out "$(u /site/)" R
    r saved; assert_eq 1 "$v" "only the missing file"
}
test_messages_and_agent() {
    need && return 0
    run "net.http.requests.crawl -l 1 -p -n -c 1 -v lbl -A 'Bot/1' -P out '$(u /site/)' R"
    assert_contains "$ERR" "lbl: 'out/index.html' saved ["
    assert_contains "$ERR" "excluded by robots.txt"
    assert_contains "$ERR" "/site/missing.html: ERROR 404"
    assert_contains "$ERR" "/site/go: 302 redirect"
}
test_on_a_session() {
    need && return 0
    net.http.requests.session S -H 'X-Crawl: yes'
    net.http.requests.crawl -s S -l 0 -p -R -n -P out "$(u /site/sub/)" R; assert_eq 0 $?
    assert_eq 'site/sub/deep.html site/sub/deeper.txt site/sub/index.html ' "$(files out)"
    assert_rc 0 'net.http.requests.verify S' "the session is left open"
}
test_errors() {
    assert_rc 2 "net.http.requests.crawl"
    assert_rc 2 "net.http.requests.crawl http://h/"
    assert_rc 2 "net.http.requests.crawl http://h/ NOMAP"
    assert_rc 2 "net.http.requests.crawl -x http://h/ R"
    assert_rc 2 "net.http.requests.crawl -l many http://h/ R"
    assert_rc 2 "net.http.requests.crawl nope R"
    assert_rc 2 "net.http.requests.crawl -s nothing http://h/ R"
    assert_rc 2 "net.http.requests.crawl http://h/ R -- -E bad"
    net.http.requests.crawl -R http://127.0.0.1:1/ R; assert_eq 1 $?
    r failed; assert_eq 1 "$v"
    r failures; assert_eq 'failed to connect to 127.0.0.1:1' "${v%"$NL"}" "the reason, without the URL"
}

# the shell TLS engine: one kept connection, its certificate checked in the background (-B)
test_tls_one_connection() {
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make the test certificates"; return 0; }
    make_certs && https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return; }
    net.http.requests.crawl -l 0 -p -n -c 1 -P out "https://localhost:$HTTPS_PORT/site/sub/" R -- -E shell -C ca.pem
    r failures; assert_eq 0 $? "$v"
    assert_eq 'robots.txt sub/deep.html sub/deeper.txt sub/index.html ' "$(files out)" "moved into place after the check"
    rq_o verify false; net.http.requests.get "https://localhost:$HTTPS_PORT/conns" O r; net.http.requests.text r v
    assert_eq 2 "${v%"$NL"}" "the crawl's connection and this one"
}
test_tls_bad_certificate() {
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make the test certificates"; return 0; }
    make_certs && https_server leaf.pem leaf.key || { [ -n "${__T_SKIP:-}" ] || fail 'no https server'; return; }
    run "net.http.requests.crawl -l 0 -p -v t -P out 'https://localhost:$HTTPS_PORT/site/sub/' R -- -E shell -C other.pem"
    assert_eq 1 "$RC"; assert_contains "$ERR" 'nothing from the connection is saved'
    assert_eq '' "$(files out)" "no file kept"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        dash) _budget=5000000 ;;
        bash3) _budget=2500000 ;;
        *) _budget=1000000 ;;
    esac
    assert_perf "$_budget" 3 "net.http.requests.crawl -l 0 -R -n -P out '$(u /site/sub/)' R"
}
