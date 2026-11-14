# import: cmd.wget
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python && http_server; }
teardown() { servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }

test_help_and_version() { run "cmd.wget --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.wget'; run "cmd.wget --version"; assert_contains "$OUT" 'cmd.wget 1.0'; }
test_default_filename_and_index() {
    need && return 0
    cmd.wget -q "$(u '/final?x=1')"; assert_eq final "$(cat final)"
    cmd.wget -q "$(u /)"; assert_eq 'hello from bashcurl tests' "$(cat index.html)"
}
test_output_document() {
    need && return 0
    cmd.wget -q -O doc "$(u /final)"; assert_eq final "$(cat doc)"
    run "cmd.wget -q -O - '$(u /final)'"; assert_eq final "$OUTL"
    mkdir d; cmd.wget -q --output-document=d/ "$(u /final)"; assert_eq final "$(cat d/final)"
}
test_directory_prefix() { need && return 0; cmd.wget -q -P a/b/c "$(u /final)"; assert_eq final "$(cat a/b/c/final)"; }
test_redirects() {
    need && return 0
    cmd.wget -q "$(u /redirect)"; assert_eq final "$(cat final)"
    run "cmd.wget --max-redirect=2 '$(u /redirect/loop)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'too many redirects'
}
test_http_error_status() { need && return 0; run "cmd.wget '$(u /status/404)'"; assert_eq 8 "$RC"; assert_eq 'not found' "$(cat 404)"; }
test_quiet_and_server_response() {
    need && return 0
    run "cmd.wget '$(u /final)'"; assert_contains "$ERR" "'./final' saved [6]"
    run "cmd.wget -q -S '$(u /final)'"; assert_contains "$ERR" 'HTTP/1.1 200'; case $ERR in *saved*) fail 'quiet printed a message' ;; esac
}
test_agent_and_header() { need && return 0; cmd.wget -q -O e -U ua/3 --header='X-Test: 7' "$(u /echo)"; assert_contains "$(cat e)" 'user-agent=ua/3'; assert_contains "$(cat e)" 'x-test=7'; }
test_argument_validation() {
    run "cmd.wget"; assert_eq 2 "$RC"
    run "cmd.wget -x http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unsupported option'
    run "cmd.wget http://a/ http://b/"; assert_eq 2 "$RC"
    run "cmd.wget --max-redirect=x http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --header=nocolon http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --tls=gnutls http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --ca-certificate=/nonexistent http://a/"; assert_eq 2 "$RC"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        sh|bash3) _budget=250000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 3 "cmd.wget -q -O /dev/null "$(u /)""
}
