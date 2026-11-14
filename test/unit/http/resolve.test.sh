# import: http.resolve

test_resolve() {
    b='http://h:81/a/b/page?x=1'
    http.resolve 'https://o/z' "$b" v; assert_eq 'https://o/z' "$v" "absolute"
    http.resolve '//o:9/z' "$b" v; assert_eq 'http://o:9/z' "$v" "scheme-relative"
    http.resolve '/z' "$b" v; assert_eq 'http://h:81/z' "$v" "absolute path"
    http.resolve 'z' "$b" v; assert_eq 'http://h:81/a/b/z' "$v" "relative"
    http.resolve 'final' 'http://h/' v; assert_eq 'http://h/final' "$v"
}
test_bad_base() { assert_rc 1 "http.resolve x 'nope' v"; }
test_bad_arguments() { assert_rc 2 "http.resolve x"; assert_rc 2 "http.resolve x http://h/ 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh|bash3) _budget=25000 _n=20 ;;
        *) _budget=1250 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "http.resolve z http://h/a/b v"
}
