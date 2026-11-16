# import: net.http.resolve

test_resolve() {
    b='http://h:81/a/b/page?x=1'
    net.http.resolve 'https://o/z' "$b" v; assert_eq 'https://o/z' "$v" "absolute"
    net.http.resolve '//o:9/z' "$b" v; assert_eq 'http://o:9/z' "$v" "scheme-relative"
    net.http.resolve '/z' "$b" v; assert_eq 'http://h:81/z' "$v" "absolute path"
    net.http.resolve 'z' "$b" v; assert_eq 'http://h:81/a/b/z' "$v" "relative"
    net.http.resolve 'final' 'http://h/' v; assert_eq 'http://h/final' "$v"
}
test_dot_segments() {
    b='http://h/a/b/c/page.html'
    net.http.resolve '../x' "$b" v; assert_eq 'http://h/a/b/x' "$v"
    net.http.resolve '../../x/./y' "$b" v; assert_eq 'http://h/a/x/y' "$v"
    net.http.resolve '../../../../x' "$b" v; assert_eq 'http://h/x' "$v" "above the root"
    net.http.resolve './' "$b" v; assert_eq 'http://h/a/b/c/' "$v"
    net.http.resolve '..' "$b" v; assert_eq 'http://h/a/b/' "$v"
    net.http.resolve '/a/./b/../c?q=../x' "$b" v; assert_eq 'http://h/a/c?q=../x' "$v" "the query is kept"
    net.http.resolve 'http://o/a/../b' "$b" v; assert_eq 'http://o/b' "$v"
    net.http.resolve 'v1.2/x' "$b" v; assert_eq 'http://h/a/b/c/v1.2/x' "$v" "dots inside a segment"
}
test_query_fragment_and_empty() {
    b='http://h/a/page?x=1#top'
    net.http.resolve '?y=2' "$b" v; assert_eq 'http://h/a/page?y=2' "$v"
    net.http.resolve '#s' "$b" v; assert_eq 'http://h/a/page?x=1#s' "$v"
    net.http.resolve '' "$b" v; assert_eq 'http://h/a/page?x=1' "$v"
}
test_bad_base() { assert_rc 1 "net.http.resolve x 'nope' v"; }
test_bad_arguments() { assert_rc 2 "net.http.resolve x"; assert_rc 2 "net.http.resolve x http://h/ 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh|bash3) _budget=25000 _n=20 ;;
        *) _budget=1250 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "net.http.resolve z http://h/a/b v"
}