# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.crawl
# import: data.map
# import: fs.file.mtime

# a fetcher that serves files from the directory site/ (no server): a GET of http://t/PATH gives
# site/PATH (index.html for a directory), Content-Type from the name, 404 when missing, a 302 for
# the file site/PATH.redirect (its content is the Location)
NL='
'
fetch() {
    case $1 in
        verify) [ "${VERIFY_FAILS:-0}" = 0 ] && return 0; eval "$3='certificate check failed: test'"; return 1 ;;
    esac
    local p=${3#http://t} f
    p=${p%%\?*}
    printf '%s\n' "$3" >>"$TEST_DIR/fetched"
    f=$TEST_DIR/site$p
    case $f in */) f=${f}index.html ;; esac
    data.map.set "$5" unverified "${UNVERIFIED:-0}"
    if [ -f "$f.redirect" ]; then
        data.map.set "$5" status_code 302; data.map.set "$5" headers "Location: $(cat "$f.redirect")$NL"; return 0
    fi
    [ -f "$f" ] || { data.map.set "$5" status_code 404; data.map.set "$5" headers ''; return 0; }
    case $4 in *If-Modified-Since:*) data.map.set "$5" status_code 304; data.map.set "$5" headers ''; return 0 ;; esac
    case $f in *.html) t=text/html ;; *) t=text/plain ;; esac
    data.map.set "$5" status_code 200
    data.map.set "$5" headers "Content-Type: $t${NL}Last-Modified: Sun, 06 Nov 1994 08:49:37 GMT$NL"
    data.map.set "$5" body "$f"
    data.map.set "$5" size 1
}
setup() {
    data.map.global R 2>/dev/null || data.map.clear R
    mkdir -p site/d
    printf '<a href="d/">d</a> <a href="a.txt">a</a> <a href="go">go</a> <a href="http://elsewhere/x">x</a> <a href="nope.html">n</a>\n' >site/index.html
    printf 'A\n' >site/a.txt
    printf '<a href="../index.html">up</a> <a href="deep.txt">deep</a>\n' >site/d/index.html
    printf 'D\n' >site/d/deep.txt
    printf '/a.txt' >site/go.redirect
    printf 'User-agent: *\nDisallow: /d/deep\n' >site/robots.txt
}
r() { data.map.get R "$1" v; }
files() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | tr '\n' ' '); }

test_walk_layout_and_counts() {
    net.http.crawl -l 0 -P out fetch ctx http://t/ R; assert_eq 1 $? "a 404 makes the status 1"
    assert_eq 't/a.txt t/d/index.html t/index.html t/robots.txt ' "$(files out)" "robots.txt obeyed, other hosts left alone"
    r saved; assert_eq 4 "$v" "index.html twice: as / and as ../index.html, as wget does"; r errors; assert_eq 1 "$v"; r failed; assert_eq 0 "$v"
    fs.file.mtime out/t/a.txt m; assert_eq 784111777 "$m" "Last-Modified"
    assert_eq 1 "$(grep -c '^http://t/a.txt$' fetched)" "each URL once, the redirect's target included"
}
test_timestamping_and_agent() {
    net.http.crawl -l 0 -R -P out fetch ctx http://t/ R
    net.http.crawl -l 0 -R -N -A Bot/1 -P out fetch ctx http://t/ R
    r kept; assert_eq 5 "$v" "304s, and the kept pages read for links"
}
test_staged_until_verified() {
    UNVERIFIED=1 VERIFY_FAILS=1
    run "net.http.crawl -R -l 0 -v t -P out fetch ctx http://t/ R"
    assert_eq 1 "$RC"; assert_contains "$ERR" 'nothing from the connection is saved'
    assert_eq '' "$(files out)"
    r failures; assert_contains "$v" 'certificate check failed: test'
    UNVERIFIED=1 VERIFY_FAILS=0
    net.http.crawl -R -p -l 0 -P ok fetch ctx http://t/d/ R; assert_eq 0 $?
    assert_eq 't/d/deep.txt t/d/index.html ' "$(files ok)" "moved into place"
}
test_bad() {
    assert_rc 2 'net.http.crawl fetch ctx http://t/'
    assert_rc 2 'net.http.crawl fetch ctx http://t/ nomap'
    assert_rc 2 'net.http.crawl -x fetch ctx http://t/ R'
    assert_rc 2 'net.http.crawl -l many fetch ctx http://t/ R'
    assert_rc 2 'net.http.crawl fetch ctx nope R'
}

test_perf() {
    case $TEST_SHELL in dash) _budget=3000000 ;; bash3) _budget=1500000 ;; *) _budget=400000 ;; esac
    assert_perf "$_budget" 3 'net.http.crawl -l 0 -R -P out fetch ctx http://t/ R' 'five URLs from files'
}
