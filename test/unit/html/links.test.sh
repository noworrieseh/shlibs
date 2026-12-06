# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: html.links
# import: data.array

all() { data.array.isarray L || data.array.global L; data.array.join L '|' j; }

test_links_in_order() {
    data.array.global L
    cat >p.html <<'X'
<!DOCTYPE html>
<html><head><link rel="stylesheet" href="style.css"><script src='app.js'></script>
<style>a { background: url(no.png) } p < q</style></head>
<body><a href="a.html">A</a> <a
   class=x HREF = 'b/c.html' >B</a> <IMG SRC=pic.png alt="x > y">
<a href="/abs?x=1&amp;y=2#f">C</a> <a name=top>no link</a> <a href="">empty</a>
<!-- <a href="commented.html"> --> <a href=" spaced.html ">D</a>
<script>if (a < b) { document.write('<a href="js.html">') }</script>
<area href="map.html"/><a href="mailto:x@y">m</a></body></html>
X
    html.links p.html L b; assert_eq 0 $?
    all; assert_eq 'style.css|app.js|a.html|b/c.html|pic.png|/abs?x=1&y=2#f|spaced.html|map.html|mailto:x@y' "$j"
    assert_eq '' "$b"
}
test_base() {
    data.array.global L
    printf '<head><base href="http://h/x/"><base href="/ignored/"></head><a href=y>y</a>' >p.html
    html.links p.html L b; assert_eq 'http://h/x/' "$b"; all; assert_eq y "$j"
}
test_entities() {
    data.array.global L
    printf '<a href="q?a=1&amp;b=&lt;&gt;&quot;&#39;&apos;&x">' >p.html
    html.links p.html L; all; assert_eq "q?a=1&b=<>\"''&x" "$j"
}
test_no_links_and_errors() {
    data.array.global L
    printf 'plain text, no tags\n' >p.html
    html.links p.html L; assert_eq 0 $?; data.array.length L n; assert_eq 0 "$n"
    assert_rc 1 "html.links missing L"
    assert_rc 2 "html.links p.html 'bad name'"
    assert_rc 2 "html.links p.html L 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global L
    : >big.html
    i=0; while [ $i -lt 200 ]; do printf '<p class="c">text <a href="page%s.html">link</a></p>\n' $i >>big.html; i=$((i + 1)); done
    assert_perf 250000 5 'html.links big.html L'   # 200 links: about 30 ms in every shell (8 times: grows with the page)
}
