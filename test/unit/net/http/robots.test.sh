# import: net.http.robots
# import: data.array

all() { data.array.join R '|' j; }

test_groups() {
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
    net.http.robots robots.txt 'Wget/1.0 (cmd.wget)' R; assert_eq 0 $?; all; assert_eq 'D/w/' "$j" "the wget group, shared with other"
    net.http.robots robots.txt 'curl/8' R; all; assert_eq 'D/private/|A/private/ok.html' "$j" "the * group"
    net.http.robots robots.txt 'googlebot' R; all; assert_eq 'D/g/' "$j"
}
test_merged_groups() {
    printf 'User-agent: a\nDisallow: /1\nUser-agent: b\nDisallow: /x\nUser-agent: a\nDisallow: /2\n' >robots.txt
    net.http.robots robots.txt a R; all; assert_eq 'D/1|D/2' "$j"
}
test_missing_and_errors() {
    assert_rc 1 "net.http.robots missing a R"; data.array.length R n; assert_eq 0 "$n"
    assert_rc 2 "net.http.robots robots.txt a 'bad name'"; assert_rc 2 "net.http.robots robots.txt a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'User-agent: *\nDisallow: /a/\nAllow: /a/b\nDisallow: /c\n\nUser-agent: x\nDisallow: /\n' >robots.txt
    assert_perf 5000 20 'net.http.robots robots.txt wget R'   # about 0.6 to 0.9 ms
}
