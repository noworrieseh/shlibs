# import: net.http.parseurl
# import: data.map

test_parts() {
    net.http.parseurl 'HTTP://Example.com:8080/a/b?q=1#frag' U
    data.map.get U scheme v; assert_eq http "$v"
    data.map.get U host v; assert_eq Example.com "$v"
    data.map.get U port v; assert_eq 8080 "$v"
    data.map.get U path v; assert_eq '/a/b?q=1' "$v"
    data.map.get U hosthdr v; assert_eq Example.com:8080 "$v"
}
test_default_ports_and_path() {
    net.http.parseurl https://example.com U
    data.map.get U port v; assert_eq 443 "$v"
    data.map.get U path v; assert_eq / "$v"
    data.map.get U hosthdr v; assert_eq example.com "$v"
    net.http.parseurl http://h:80/x U; data.map.get U hosthdr v; assert_eq h "$v"
}
test_invalid() {
    assert_rc 1 "net.http.parseurl 'not a url' U"
    assert_rc 1 "net.http.parseurl ftp://example.com/ U"
    net.http.parseurl ftp://x/ U; assert_eq 'unsupported scheme: ftp' "$HTTP_ERROR"
}
test_bad_arguments() { assert_rc 2 "net.http.parseurl http://x/"; assert_rc 2 "net.http.parseurl http://x/ 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3) _budget=5000 _n=50 ;;   # about 900 us in bash 3.2
        sh) _budget=25000 _n=20 ;;   # about 4.5 ms: str.rematch runs sed
        *) _budget=1500 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "net.http.parseurl http://example.com:8080/a U"
}
