# import: cmd.curl
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/support/certs.sh"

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
# --tls shell without --cacert or -k finds a CA bundle (here $CURL_CA_BUNDLE), so the request reaches
# the engine instead of stopping at net.http.fetch's "found no CA bundle"
test_shell_tls_finds_a_ca_bundle() {
    : >ca.pem; CURL_CA_BUNDLE=$PWD/ca.pem
    run "cmd.curl --tls shell https://127.0.0.1:1/"; unset CURL_CA_BUNDLE
    assert_eq 1 "$RC"
    case $TEST_SHELL in
        bash|bash3|zsh) assert_contains "$ERR" 'failed to connect to 127.0.0.1:1' ;;   # the pure-shell engine runs
        *)    assert_contains "$ERR" 'needs bash or zsh' ;;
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

# -X sets the method (with or without a body); -I is HEAD
test_request_method() {
    need && return 0
    run "cmd.curl -X PUT -d z=1 '$(u /echo)'"; assert_contains "$OUT" 'method=PUT'; assert_contains "$OUT" 'body=z=1'
    run "cmd.curl -X put '$(u /echo)'"; assert_contains "$OUT" 'method=PUT' "the method is upper-cased"
    run "cmd.curl --request POST '$(u /echo)'"; assert_contains "$OUT" 'method=POST'
    run "cmd.curl -X 'GET X' http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'whitespace'
}
test_data_urlencode_forms() {
    need && return 0
    printf 'v w' >f
    run "cmd.curl --data-urlencode 'a b' --data-urlencode n@f --data-urlencode @f '$(u /echo)'"
    assert_contains "$OUT" 'body=a%20b&n=v%20w&v%20w' "content, name@file and @file"
    run "cmd.curl --data-urlencode n@/nonexistent '$(u /echo)'"; assert_eq 1 "$RC"
}
# -b as a cookie string; -c writes a Netscape cookie file
test_cookie_string_and_jar_file() {
    need && return 0
    run "cmd.curl -b 'a=1; b=2' '$(u /echo)'"; assert_contains "$OUT" 'cookie=a=1; b=2'
    cmd.curl -s -c jar -o /dev/null "$(u /cookies/set)"
    assert_contains "$(cat jar)" '# Netscape HTTP Cookie File'
    assert_contains "$(cat jar)" "$(printf 'sid\tabc')"
    run "cmd.curl -b /nonexistent/jar '$(u /echo)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'cannot read cookie file'
}
# -v: the request on stderr, the body still on stdout
test_verbose() {
    need && return 0
    run "cmd.curl -v '$(u /final)'"; assert_eq 0 "$RC"; assert_eq final "$OUTL"
    assert_contains "$ERR" '> GET /final HTTP/1.1'; assert_contains "$ERR" '> User-Agent: cmd.curl/1.0'
}
# -D - writes the headers to stdout, before the body; -w escapes
test_dump_header_stdout_and_write_out_escapes() {
    need && return 0
    run "cmd.curl -s -D - '$(u /final)'"; assert_contains "$OUT" 'HTTP/1.1 200 OK'; assert_contains "$OUT" 'Content-Type: text/plain'
    cr=$(printf '\r'); assert_eq "$(printf '\nfinal')" "${OUTL##*"$cr"}" "the body after the headers' blank line"
    assert_eq "$(printf '200\t6')" "$(cmd.curl -s -o /dev/null -w '%{http_code}\t%{size_download}\n' "$(u /final)")"
}
# --max-time and --connect-timeout (/delay answers after 0.5 s), with curl's statuses: 28 for a time
# limit that ran out, 2 for one that is not a number
test_time_limits() {
    need && return 0
    run "cmd.curl --max-time 0.2 '$(u /delay)'"; assert_eq 28 "$RC"; assert_contains "$ERR" 'maximum time exceeded'
    run "cmd.curl -s --max-time 0.2 '$(u /delay)'"; assert_eq 28 "$RC" "-s"; assert_eq '' "$ERR"
    run "cmd.curl --connect-timeout 3 --max-time 5 '$(u /delay)'"; assert_eq 0 "$RC"; assert_eq delayed "$OUTL"
    run "cmd.curl --max-time x '$(u /)'"; assert_eq 2 "$RC"; assert_contains "$ERR" 'nonnegative numbers'
    run "cmd.curl --connect-timeout -1 '$(u /)'"; assert_eq 2 "$RC"
    run "cmd.curl http://127.0.0.1:1/"; assert_eq 1 "$RC" "other failures stay 1"
}
# --proxy: the test server answers an absolute target itself, so it can stand in for a proxy
test_proxy() {
    need && return 0
    run "cmd.curl --proxy 127.0.0.1:$HTTP_PORT http://example.invalid/echo"
    assert_eq 0 "$RC"; assert_contains "$OUT" 'target=http://example.invalid/echo'
}
test_output_conflicts_and_urls() {
    need && return 0
    run "cmd.curl -O -o x '$(u /final)'"; assert_eq 1 "$RC"; assert_contains "$ERR" '-O and -o cannot be used together'
    run "cmd.curl '$(u /)' '$(u /final)'"; assert_eq final "$OUTL" "several URLs: the last one"
}
# the long spellings, all in one command
test_long_options() {
    need && return 0
    run "cmd.curl --silent --show-error --fail --location --include --header 'X-Test: 9' --user u:p --user-agent ua/9 --output o --dump-header d --write-out '%{http_code}' --cookie c=1 --cookie-jar j '$(u /redirect)'"
    assert_eq 0 "$RC"; assert_eq 200 "$OUT"; assert_contains "$(cat o)" 'final'; assert_contains "$(cat d)" 'HTTP/1.1 200'
    run "cmd.curl --silent --data a=1 --request PUT --header 'X-Test: 9' --user-agent ua/9 --cookie c=1 '$(u /echo)'"
    assert_contains "$OUT" 'method=PUT'; assert_contains "$OUT" 'x-test=9'; assert_contains "$OUT" 'user-agent=ua/9'; assert_contains "$OUT" 'cookie=c=1'
    run "cmd.curl --head '$(u /)'"; assert_contains "$OUT" 'Content-Length: 26'
    run "cmd.curl --remote-name '$(u /final)'"; assert_eq final "$(cat final)"
}

# ---- https ------------------------------------------------------------------
# The shell TLS engine (lib/net/tls) is the main HTTPS engine and the default where it runs: bash
# (3.2 included) and zsh.  One server and one set of certificates for each test (make_certs).
shell_tls() { case $TEST_SHELL in bash|bash3|zsh) return 0 ;; *) return 1 ;; esac; }
need_https() { have_openssl && net_have_python && make_certs && https_server leaf.pem leaf.key && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0; }
s() { printf 'https://localhost:%s%s' "$HTTPS_PORT" "$1"; }
test_https_cacert() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.curl --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC" "$ERR"; assert_eq final "$OUTL"
    run "cmd.curl --tls shell --cacert ca.pem '$(s /final)'"; assert_eq final "$OUTL" "--tls shell"
    run "cmd.curl -sS --cacert other.pem '$(s /final)'"; assert_eq 1 "$RC" "a CA that did not sign the server's certificate"
    assert_contains "$ERR" 'certificate chain does not reach a supplied CA'
    run "cmd.curl --cacert /nonexistent '$(s /final)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'cannot read CA bundle'
}
test_https_insecure() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.curl -k '$(s /final)'"; assert_eq 0 "$RC"; assert_eq final "$OUTL"
    run "cmd.curl --insecure '$(s /final)'"; assert_eq final "$OUTL"
}
# no --cacert: $CURL_CA_BUNDLE first, as curl does, then $SSL_CERT_FILE
test_https_ca_bundle_from_the_environment() {
    shell_tls || return 0
    need_https && return 0
    CURL_CA_BUNDLE=$PWD/ca.pem; run "cmd.curl '$(s /final)'"; unset CURL_CA_BUNDLE
    assert_eq 0 "$RC" "$ERR"; assert_eq final "$OUTL" "\$CURL_CA_BUNDLE"
    SSL_CERT_FILE=$PWD/ca.pem; run "cmd.curl '$(s /final)'"; unset SSL_CERT_FILE
    assert_eq 0 "$RC" "$ERR"; assert_eq final "$OUTL" "\$SSL_CERT_FILE"
    CURL_CA_BUNDLE=$PWD/other.pem; run "cmd.curl -s '$(s /final)'"; unset CURL_CA_BUNDLE
    assert_eq 1 "$RC" "a wrong \$CURL_CA_BUNDLE"
}
# redirects, -w, -i, -f, a POST and a cookie over HTTPS
test_https_requests() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.curl -sL --cacert ca.pem -w ' %{http_code} %{url_effective}' '$(s /redirect)'"
    assert_eq "final
 200 $(s /final)" "$OUT"
    run "cmd.curl -i --cacert ca.pem '$(s /final)'"; assert_contains "$OUT" 'HTTP/1.1 200'
    run "cmd.curl -sf --cacert ca.pem '$(s /status/404)'"; assert_eq 22 "$RC"
    run "cmd.curl --cacert ca.pem -d a=1 -b c=2 '$(s /echo)'"; assert_contains "$OUT" 'method=POST'; assert_contains "$OUT" 'body=a=1'; assert_contains "$OUT" 'cookie=c=2'
}
# with a time limit the default is openssl (the shell engine has none); an explicit --tls shell refuses it
test_https_time_limit_engine() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.curl --tls shell --max-time 5 --cacert ca.pem '$(s /final)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'time limits are not supported'
}
test_https_shell_engine_elsewhere() {
    shell_tls && return 0
    run "cmd.curl --tls shell -k https://localhost:1/"; assert_eq 1 "$RC"; assert_contains "$ERR" 'needs bash or zsh'
}
# the openssl engine (secondary), against a server that closes without a TLS close_notify
test_https_openssl() {
    need_https && return 0
    run "cmd.curl --tls openssl --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC"; assert_eq final "$OUTL"
    run "cmd.curl --tls openssl -k '$(s /final)'"; assert_eq 0 "$RC"; assert_eq final "$OUTL"
    run "cmd.curl -sS --tls openssl --cacert other.pem '$(s /final)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'certificate verification failed'
    run "cmd.curl --tls openssl --connect-timeout 3 --max-time 5 --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC" "time limits over openssl: $ERR"; assert_eq final "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        sh|bash3) _budget=250000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 3 "cmd.curl -s -o /dev/null "$(u /)""
}
