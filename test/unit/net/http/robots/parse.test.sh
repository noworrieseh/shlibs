# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.robots.parse
# import: data.array

all() { data.array.isarray R || data.array.global R; data.array.join R '|' j; }

test_groups() {
    data.array.global R
    cat >robots.txt <<'X'
# comment
User-agent: Googlebot
Disallow: /g/

User-agent: *
Disallow: /private/   # trailing comment
Allow: /private/ok.html
Disallow:
Crawl-delay: 5

user-agent: other
USER-AGENT: wget
disallow: /w/
Sitemap: http://h/sitemap.xml
X
    net.http.robots.parse robots.txt 'Wget/1.0 (cmd.wget)' R; assert_eq 0 $?; all; assert_eq 'D/w/' "$j" "the wget group, shared with other"
    net.http.robots.parse robots.txt 'curl/8' R; all; assert_eq 'D/private/|A/private/ok.html' "$j" "the * group"
    net.http.robots.parse robots.txt 'googlebot' R; all; assert_eq 'D/g/' "$j"
}
test_merged_groups() {
    data.array.global R
    printf 'User-agent: a\nDisallow: /1\nUser-agent: b\nDisallow: /x\nUser-agent: a\nDisallow: /2\n' >robots.txt
    net.http.robots.parse robots.txt a R; all; assert_eq 'D/1|D/2' "$j"
}
test_missing_and_errors() {
    data.array.global R
    assert_rc 1 "net.http.robots.parse missing a R"; data.array.length R n; assert_eq 0 "$n"
    assert_rc 2 "net.http.robots.parse robots.txt a 'bad name'"; assert_rc 2 "net.http.robots.parse robots.txt a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global R
    printf 'User-agent: *\nDisallow: /a/\nAllow: /a/b\nDisallow: /c\n\nUser-agent: x\nDisallow: /\n' >robots.txt
    assert_perf 5000 20 'net.http.robots.parse robots.txt wget R'   # about 0.6 to 0.9 ms
}
