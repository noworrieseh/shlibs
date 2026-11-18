# import: cmd.curl
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python && http_server; }
teardown() { servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }

test_get() { need && return 0; run "cmd.curl '$(u /)'"; assert_eq 0 "$RC"; assert_eq 'hello from bashcurl tests' "$OUTL"; }
test_help_and_version() { run "cmd.curl --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'; run "cmd.curl --version"; assert_contains "$OUT" 'cmd.curl 1.0'; }
test_usage_errors() {
    run "cmd.curl"; assert_eq 2 "$RC"
    run "cmd.curl --bogus http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unknown option: --bogus'
    run "cmd.curl -H"; assert_eq 2 "$RC"; assert_contains "$ERR" '-H requires argument'
    run "cmd.curl --tls gnutls http://x/"; assert_eq 2 "$RC"
    run "cmd.curl -d @/nonexistent http://x/"; assert_eq 1 "$RC"; assert_contains "$ERR" 'cannot read data file'
}
# docopt parses the options: the last of a repeated option wins, values may be attached, -h/--help
# do not exit the caller, and usage errors are printed even with -s
test_docopt_command_line() {
    run "cmd.curl -X GET -X POST http://127.0.0.1:1/"; assert_eq 1 "$RC" "-X twice parses (then fails to connect)"
    run "cmd.curl -sSo/dev/null http://127.0.0.1:1/"; assert_eq 1 "$RC" "attached -o value"
    run "cmd.curl --help http://x/"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'
    run "cmd.curl -s --bogus http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unknown option: --bogus'
    run "cmd.curl -X '' http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'requires an argument'
    run "cmd.curl -k"; assert_eq 2 "$RC"; assert_contains "$ERR" 'Usage: cmd.curl'
    (cmd.curl --help >/dev/null); assert_eq 0 "$?"
    shlibs.set docopt.var NOTCURL; run "cmd.curl --version"; shlibs.reset docopt.var
    assert_contains "$OUT" 'cmd.curl 1.0' "a caller's docopt.var does not matter"
}
# --tls bash without --cacert or -k finds a CA bundle (here $CURL_CA_BUNDLE), so the request reaches
# the engine instead of stopping at net.http.fetch's "needs -C (a CA file) or -k"
test_bash_tls_finds_a_ca_bundle() {
    : >ca.pem; CURL_CA_BUNDLE=$PWD/ca.pem
    run "cmd.curl --tls bash https://127.0.0.1:1/"; unset CURL_CA_BUNDLE
    assert_eq 1 "$RC"
    case $TEST_SHELL in
        bash|zsh) assert_contains "$ERR" 'failed to connect to 127.0.0.1:1' ;;   # the pure-shell engine runs
        *)    assert_contains "$ERR" 'needs bash 4.3 or later' ;;
    esac
}
test_invalid_url_and_scheme() { run "cmd.curl nope"; assert_eq 1 "$RC"; assert_contains "$ERR" 'invalid URL'; run "cmd.curl ftp://x/"; assert_contains "$ERR" 'unsupported scheme'; }
test_post_data_forms() {
    need && return 0
    run "cmd.curl -d a=1 -d b=2 '$(u /echo)'"; assert_contains "$OUT" 'method=POST'; assert_contains "$OUT" 'body=a=1&b=2'
    printf 'x=1\r\ny=2\n' >form
    run "cmd.curl -d @form '$(u /echo)'"; assert_contains "$OUT" 'body=x=1y=2'
    run "cmd.curl --data-raw @form '$(u /echo)'"; assert_contains "$OUT" 'body=@form'
    run "cmd.curl --data-binary @form '$(u /echo)'"; assert_contains "$OUT" 'content-length=9'
    run "cmd.curl --data-urlencode 'q=a b&c' '$(u /echo)'"; assert_contains "$OUT" 'body=q=a%20b%26c'
}
test_headers_auth_agent() {
    need && return 0
    run "cmd.curl -H 'X-Test: 1' -u u:p -A ua/2 '$(u /echo)'"
    assert_contains "$OUT" 'x-test=1'
    assert_contains "$OUT" 'authorization=Basic dTpw'
    assert_contains "$OUT" 'user-agent=ua/2'
}
test_include_head_and_dump() {
    need && return 0
    run "cmd.curl -i '$(u /)'"; assert_contains "$OUT" 'HTTP/1.1 200'; assert_contains "$OUT" 'hello from bashcurl tests'
    run "cmd.curl -I '$(u /)'"; assert_contains "$OUT" 'Content-Length: 26'; case $OUT in *hello*) fail 'HEAD printed a body' ;; esac
    run "cmd.curl -D hdrs '$(u /)'"; assert_contains "$(cat hdrs)" 'HTTP/1.1 200'
}
test_redirects_and_write_out() {
    need && return 0
    run "cmd.curl -sL -w '%{http_code} %{url_effective} %{size_download}' '$(u /redirect)'"
    assert_eq "final
200 $(u /final) 6" "$OUT"
}
test_fail() { need && return 0; run "cmd.curl -f '$(u /status/404)'"; assert_eq 22 "$RC"; assert_contains "$ERR" 'HTTP response code 404'; run "cmd.curl -sf '$(u /status/500)'"; assert_eq 22 "$RC"; assert_eq '' "$ERR"; }
test_silent_and_show_error() { run "cmd.curl -s http://127.0.0.1:1/"; assert_eq 1 "$RC"; assert_eq '' "$ERR"; run "cmd.curl -sS http://127.0.0.1:1/"; assert_contains "$ERR" 'failed to connect'; }
test_output_files() {
    need && return 0
    cmd.curl -o out.bin "$(u /binary)" 2>/dev/null
    printf '\000\001\002\377A\000' >want; assert_ok "cmp -s want out.bin"
    cmd.curl -O "$(u /final)"; assert_eq final "$(cat final)"
    run "cmd.curl -o /nonexistent/dir/f '$(u /)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'cannot write'
}
test_cookie_jar() { need && return 0; cmd.curl -c jar "$(u /cookies/set)"; run "cmd.curl -b jar '$(u /echo)'"; assert_contains "$OUT" 'cookie=sid=abc'; }
test_chunked() { need && return 0; run "cmd.curl '$(u /chunked)'"; assert_eq chunked-body "$OUTL"; run "cmd.curl '$(u /bad-chunk)'"; assert_eq 1 "$RC"; }
test_double_dash() { need && return 0; run "cmd.curl -- '$(u /)'"; assert_eq 0 "$RC"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        sh|bash3) _budget=250000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 3 "cmd.curl -s -o /dev/null "$(u /)""
}
