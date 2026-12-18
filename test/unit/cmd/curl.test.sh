# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.curl
# import: data.map
# import: data.array
# import: net.tcp.tool
# import: setting.set
. "$TEST_ROOT/test/support/net.sh"
. "$TEST_ROOT/test/support/certs.sh"

setup() { net_have_python && http_server; }
teardown() { servers_stop; }
# A returned 0 means "skip" here and in need(): dash has no sockets, so it needs a connector.
need_tcp() {
    [ "$TEST_SHELL" = dash ] || return 1
    net.tcp.tool 127.0.0.1 1 cmd || { skip_on dash "nc, ncat or socat is needed for dash sockets"; return 0; }
    return 1
}
need() {
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    need_tcp && return 0
    return 1
}
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }

test_get() { need && return 0; run "cmd.curl '$(u /)'"; assert_eq 0 "$RC"; assert_eq 'hello from bashcurl tests' "$OUTL"; }
# cmd.curl emulates a binary: a call leaves none of its variables, maps or arrays behind
test_no_state_between_calls() {
    need && return 0
    cmd.curl -s -H 'X-A: 1' -d a=1 -o out "$(u /echo)"; assert_eq 0 $?
    for v in __cmd_curl_url __cmd_curl_out __cmd_curl_n __cmd_curl_i __cmd_curl_v __cmd_curl_rc; do
        eval "[ -z \"\${$v+x}\" ]" || fail "$v is still set"
    done
    for m in __cmd_curl_args __cmd_curl_args_TYPE; do run "data.map.ismap $m"; assert_ne 0 "$RC" "$m is gone"; done
    for a in __cmd_curl_bytes __cmd_curl_args_NAMES; do run "data.array.isarray $a"; assert_ne 0 "$RC" "$a is gone"; done
}
test_help_and_version() { run "cmd.curl --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'; run "cmd.curl --version"; assert_contains "$OUT" 'cmd.curl 1.0'; }
# --help and --version win over a bad value or an unreadable data file, as in curl
test_help_and_version_come_first() {
    run "cmd.curl --help -d @/nonexistent http://x/"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'
    run "cmd.curl -X '' --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'
    run "cmd.curl --max-time abc --version"; assert_eq 0 "$RC"; assert_contains "$OUT" 'cmd.curl 1.0'
}
test_usage_errors() {
    run "cmd.curl"; assert_eq 2 "$RC"
    run "cmd.curl --bogus http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unknown option: --bogus'
    run "cmd.curl -H"; assert_eq 2 "$RC"; assert_contains "$ERR" '-H requires argument'
    run "cmd.curl --tls gnutls http://x/"; assert_eq 2 "$RC"
    run "cmd.curl -d @/nonexistent http://x/"; assert_eq 26 "$RC" "curl's 26: a data file it cannot read"
    assert_contains "$ERR" 'option --data: error encountered when reading a file: /nonexistent'
    run "cmd.curl --max-time abc http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --max-time: expected a non-negative number: abc'
    run "cmd.curl --max-time -1 http://x/"; assert_eq 2 "$RC" 'a negative time limit'
    run "cmd.curl -o '' http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'blank argument where content is expected'
}
# a header or user agent holding a carriage return or a newline is refused before anything is sent:
# net.http.requests refuses it (InvalidHeader), curl's 43 (CURLE_BAD_FUNCTION_ARGUMENT; curl itself
# would send it)
test_line_breaks_refused() {
    cr=$(printf '\r')
    run "cmd.curl -H 'X-A: a${cr}b' http://127.0.0.1:1/"; assert_eq 43 "$RC"; assert_contains "$ERR" 'header values cannot contain line breaks'
    run "cmd.curl -H 'X-A: a
b' http://127.0.0.1:1/"; assert_eq 43 "$RC"; assert_contains "$ERR" 'line break'
    run "cmd.curl -A 'agent${cr}x' http://127.0.0.1:1/"; assert_eq 43 "$RC"; assert_contains "$ERR" 'header values cannot contain line breaks'
}
# docopt parses the options: the last of a repeated option wins, values may be attached, -h/--help
# do not exit the caller, and usage errors are printed even with -s
test_docopt_command_line() {
    run "cmd.curl -X GET -X POST http://127.0.0.1:1/"; assert_eq 7 "$RC" "-X twice parses (then fails to connect: 7)"
    run "cmd.curl -sSo/dev/null http://127.0.0.1:1/"; assert_eq 7 "$RC" "attached -o value"
    run "cmd.curl --help http://x/"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.curl'
    run "cmd.curl -s --bogus http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unknown option: --bogus'
    run "cmd.curl -X '' http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --request: blank argument where content is expected'
    run "cmd.curl -k"; assert_eq 2 "$RC"; assert_contains "$ERR" 'Usage: cmd.curl'
    (cmd.curl --help >/dev/null); assert_eq 0 "$?"
    setting.set docopt.var NOTCURL; run "cmd.curl --version"; setting.set docopt.var
    assert_contains "$OUT" 'cmd.curl 1.0' "a caller's docopt.var does not matter"
}
# --tls shell without --cacert or -k finds a CA bundle (here $CURL_CA_BUNDLE), so the request reaches
# the engine instead of stopping at net.http.client.fetch's "found no CA bundle"
test_shell_tls_finds_a_ca_bundle() {
    : >ca.pem; CURL_CA_BUNDLE=$PWD/ca.pem
    run "cmd.curl --tls shell https://127.0.0.1:1/"; unset CURL_CA_BUNDLE
    assert_eq 7 "$RC"
    case $TEST_SHELL in
        bash|bash3|zsh|dash|ksh) assert_contains "$ERR" 'failed to connect to 127.0.0.1:1' ;;   # the pure-shell engine runs
        *)    assert_contains "$ERR" 'the shell TLS engine is not available in this shell' ;;
    esac
}
# curl's 3 for a URL it cannot parse, 1 for a protocol it does not support
test_invalid_url_and_scheme() {
    run "cmd.curl nope"; assert_eq 3 "$RC"; assert_contains "$ERR" 'invalid URL'
    run "cmd.curl ftp://x/"; assert_eq 1 "$RC"; assert_contains "$ERR" 'unsupported protocol: ftp'
}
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
test_silent_and_show_error() { run "cmd.curl -s http://127.0.0.1:1/"; assert_eq 7 "$RC"; assert_eq '' "$ERR"; run "cmd.curl -sS http://127.0.0.1:1/"; assert_contains "$ERR" 'failed to connect'; }
test_output_files() {
    need && return 0
    cmd.curl -o out.bin "$(u /binary)" 2>/dev/null
    printf '\000\001\002\377A\000' >want; assert_ok "cmp -s want out.bin"
    cmd.curl -O "$(u /final)"; assert_eq final "$(cat final)"
    run "cmd.curl -o /nonexistent/dir/f '$(u /)'"; assert_eq 23 "$RC" "curl's 23: output it cannot write"; assert_contains "$ERR" 'cannot write'
}
test_cookie_jar() { need && return 0; cmd.curl -c jar "$(u /cookies/set)"; run "cmd.curl -b jar '$(u /echo)'"; assert_contains "$OUT" 'cookie=sid=abc'; }
test_chunked() { need && return 0; run "cmd.curl '$(u /chunked)'"; assert_eq chunked-body "$OUTL"; run "cmd.curl '$(u /bad-chunk)'"; assert_eq 56 "$RC" "curl's 56: a failure receiving the body"; }
test_double_dash() { need && return 0; run "cmd.curl -- '$(u /)'"; assert_eq 0 "$RC"; }

# -X sets the method (with or without a body); -I is HEAD
test_request_method() {
    need && return 0
    run "cmd.curl -X PUT -d z=1 '$(u /echo)'"; assert_contains "$OUT" 'method=PUT'; assert_contains "$OUT" 'body=z=1'
    run "cmd.curl -X put '$(u /echo)'"; assert_contains "$OUT" 'method=PUT' "the method is upper-cased"
    run "cmd.curl --request POST '$(u /echo)'"; assert_contains "$OUT" 'method=POST'
    run "cmd.curl -X 'GET X' http://x/"; assert_eq 43 "$RC" 'refused by net.http.requests (curl would send it)'; assert_contains "$ERR" 'invalid method: GET X'
}
test_data_urlencode_forms() {
    need && return 0
    printf 'v w' >f
    run "cmd.curl --data-urlencode 'a b' --data-urlencode n@f --data-urlencode @f '$(u /echo)'"
    assert_contains "$OUT" 'body=a%20b&n=v%20w&v%20w' "content, name@file and @file"
    run "cmd.curl --data-urlencode n@/nonexistent '$(u /echo)'"; assert_eq 26 "$RC"
}
# Data files are read 8 KB at a time (io.fd.readwords): a file of several pieces, and standard input.
test_data_files_in_pieces() {
    need && return 0
    head -c 9000 /dev/zero | tr '\000' x >big; printf '\r\n' >>big; head -c 9000 /dev/zero | tr '\000' y >>big
    run "cmd.curl -d @big '$(u /echo)'"
    assert_contains "$OUT" 'content-length=18000' "CR and LF dropped across the pieces"
    printf 'a b\nc' >f
    run "cmd.curl --data-urlencode n@- '$(u /echo)' <f"; assert_contains "$OUT" 'body=n=a%20b%0Ac' "@- is standard input"
    run "cmd.curl -d @- '$(u /echo)' <f"; assert_contains "$OUT" 'body=a bc'
}
# -b as a cookie string; -c writes a Netscape cookie file
test_cookie_string_and_jar_file() {
    need && return 0
    run "cmd.curl -b 'a=1; b=2' '$(u /echo)'"; assert_contains "$OUT" 'cookie=a=1; b=2'
    cmd.curl -s -c jar -o /dev/null "$(u /cookies/set)"
    assert_contains "$(cat jar)" '# Netscape HTTP Cookie File'
    assert_contains "$(cat jar)" "$(printf 'sid\tabc')"
    # a cookie file that is not there is no cookies yet, as with curl (-b jar -c jar on a first run)
    run "cmd.curl -b /nonexistent/jar '$(u /echo)'"; assert_eq 0 "$RC"; case $OUT in *cookie=*) fail 'a cookie was sent' ;; esac
    run "cmd.curl -b jar2 -c jar2 '$(u /cookies/set)'"; assert_eq 0 "$RC"; assert_contains "$(cat jar2)" "$(printf 'sid\tabc')"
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
    run "cmd.curl -s -o /dev/null -w '%{http_code}\t%{size_download}\n' '$(u /final)'"
    assert_eq "$(printf '200\t6')" "$OUTL"
}
# --max-time and --connect-timeout (/delay answers after 0.5 s), with curl's statuses: 28 for a time
# limit that ran out, 2 for one that is not a number
test_time_limits() {
    need && return 0
    run "cmd.curl --max-time 0.2 '$(u /delay)'"; assert_eq 28 "$RC"; assert_contains "$ERR" 'no response within 0.2 seconds'
    run "cmd.curl -s --max-time 0.2 '$(u /delay)'"; assert_eq 28 "$RC" "-s"; assert_eq '' "$ERR"
    run "cmd.curl --connect-timeout 3 --max-time 5 '$(u /delay)'"; assert_eq 0 "$RC"; assert_eq delayed "$OUTL"
    run "cmd.curl --max-time x '$(u /)'"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --max-time: expected a non-negative number: x'
    run "cmd.curl --connect-timeout -1 '$(u /)'"; assert_eq 2 "$RC"
    run "cmd.curl http://127.0.0.1:1/"; assert_eq 7 "$RC" "a refused connection is curl's 7"
}
# --proxy: the test server answers an absolute target itself, so it can stand in for a proxy
test_proxy() {
    need && return 0
    run "cmd.curl --proxy 127.0.0.1:$HTTP_PORT http://example.invalid/echo"
    assert_eq 0 "$RC"; assert_contains "$OUT" 'target=http://example.invalid/echo'
}
test_output_conflicts_and_urls() {
    need && return 0
    run "cmd.curl -O -o x '$(u /final)'"; assert_eq 0 "$RC" '-O with -o is not an error (curl)'; assert_eq final "$(cat x)" '-o names the file'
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

# each program net.tcp.tool can connect with (the setting net.tcp.tool), where cmd.curl uses one: plain
# http in sh, bash 3.2 and with time limits in zsh (bash 4.3+ has /dev/tcp for both).  /delay answers
# after 0.5 s, past the 0.5 s socat waits after its input ends unless -t says longer
test_each_connect_program() {
    need && return 0
    for p in nc ncat socat; do
        command -v "$p" >/dev/null 2>&1 || continue
        SHLIBS_CFG_net_tcp_tool=$p
        run "cmd.curl '$(u /final)'"; assert_eq 0 "$RC" "$p: $ERR"; assert_eq final "$OUTL" "$p"
        run "cmd.curl -d a=1 '$(u /echo)'"; assert_contains "$OUT" 'body=a=1' "$p"
        run "cmd.curl '$(u /delay)'"; assert_eq delayed "$OUTL" "$p: a late reply"
        run "cmd.curl --connect-timeout 3 --max-time 5 '$(u /delay)'"; assert_eq delayed "$OUTL" "$p: with time limits"
        run "cmd.curl --max-time 0.2 '$(u /delay)'"; assert_eq 28 "$RC" "$p: --max-time"
        run "cmd.curl -sS http://127.0.0.1:1/"; assert_eq 7 "$RC" "$p: refused"; assert_contains "$ERR" 'failed to connect' "$p"
    done
    SHLIBS_CFG_net_tcp_tool=auto
}

# ---- https ------------------------------------------------------------------
# Each test runs with every engine the shell has (engines): the shell TLS engine (lib/net/tls, bash
# with 3.2 included, zsh and dash/sh) and ext (the external TLS client, every shell), and once with
# no --tls, the default.
# The server is test/support/http_server.py over TLS 1.3, which closes
# without a TLS close_notify, with the test CA's leaf for localhost and 127.0.0.1 (make_certs); a
# second server has a leaf for another name, other.test (other_server).
shell_tls() { case $TEST_SHELL in bash|bash3|zsh|dash|ksh) return 0 ;; *) return 1 ;; esac; }
engines() { if shell_tls; then echo 'shell ext'; else echo ext; fi; }
need_https() {
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed for the test server"; return 0; }
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    need_tcp && return 0
    make_certs && https_server leaf.pem leaf.key && return 1
    skip_on "$TEST_SHELL" "the https test server could not start"; return 0
}
s() { printf 'https://localhost:%s%s' "$HTTPS_PORT" "$1"; }
other_server() {
    openssl ecparam -name prime256v1 -genkey -noout -out o.key 2>/dev/null &&
    openssl req -new -key o.key -subj /CN=other.test -out o.csr 2>/dev/null &&
    printf 'subjectAltName=DNS:other.test\nextendedKeyUsage=serverAuth\n' >oext &&
    openssl x509 -req -in o.csr -CA ca.pem -CAkey ca.key -CAcreateserial -sha256 -days 1 -extfile oext -out o.pem 2>/dev/null || return 1
    __os_pid=$HTTPS_PID __os_port=$HTTPS_PORT; HTTPS_PID=
    https_server o.pem o.key || return 1
    OTHER_PORT=$HTTPS_PORT OTHER_PID=$HTTPS_PID HTTPS_PID=$__os_pid HTTPS_PORT=$__os_port
}
other_stop() { [ -z "${OTHER_PID:-}" ] || { kill "$OTHER_PID" 2>/dev/null; wait "$OTHER_PID" 2>/dev/null; OTHER_PID=; }; }

test_https_cacert() {
    need_https && return 0
    run "cmd.curl --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC" "the default: $ERR"; assert_eq final "$OUTL"
    for e in $(engines); do
        run "cmd.curl --tls $e --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC" "$e: $ERR"; assert_eq final "$OUTL" "$e"
        run "cmd.curl --tls $e --cacert ca.pem 'https://127.0.0.1:$HTTPS_PORT/final'"; assert_eq final "$OUTL" "$e: an IP address"
        run "cmd.curl -sS --tls $e --cacert other.pem '$(s /final)'"; assert_eq 60 "$RC" "$e: a CA that did not sign the certificate (curl's 60)"
    done
    run "cmd.curl --cacert /nonexistent '$(s /final)'"; assert_eq 77 "$RC" "curl's 77"; assert_contains "$ERR" 'cannot read the CA bundle /nonexistent'
    run "cmd.curl --cacert /nonexistent '$(u /final)'"; assert_eq 0 "$RC" 'not opened for http, as with curl'
}
# Dash's pure-shell GCM can miss peers' handshake deadlines with large certificate flights. When that
# exact pre-request write fails, the request layer retries with its external TLS engine; no HTTP data
# has been sent yet. This stubs only the shell handshake so the fallback is deterministic offline.
test_https_shell_handshake_falls_back_to_ext() {
    [ "$TEST_SHELL" = dash ] || return 0
    need_https && return 0
    shlibs.import net.tls.open ext.tls.avail
    __ext_tls_avail || { skip_on dash 'an external TLS client is needed for handshake fallback'; return 0; }
    __net_tls_open() { TLS_ERROR='failed writing Finished record'; return 1; }
    run "cmd.curl -sS --cacert ca.pem '$(s /final)'"
    assert_eq 0 "$RC" "$ERR"
    assert_eq final "$OUTL"
}
test_https_hostname_mismatch() {
    need_https && return 0
    other_server || { fail 'no second server'; return; }
    for e in $(engines); do
        run "cmd.curl -sS --tls $e --cacert ca.pem 'https://localhost:$OTHER_PORT/final'"
        assert_eq 60 "$RC" "$e: a certificate for other.test"; assert_eq '' "$OUT" "$e: nothing printed"
        run "cmd.curl -k --tls $e 'https://localhost:$OTHER_PORT/final'"; assert_eq final "$OUTL" "$e: -k"
    done
    other_stop
}
test_https_insecure() {
    need_https && return 0
    for e in $(engines); do
        run "cmd.curl --tls $e -k '$(s /final)'"; assert_eq 0 "$RC" "$e: $ERR"; assert_eq final "$OUTL" "$e"
        run "cmd.curl --tls $e --insecure '$(s /final)'"; assert_eq final "$OUTL" "$e: --insecure"
    done
}
# no --cacert: $CURL_CA_BUNDLE, as curl does with any engine (-k: nothing to check), then $SSL_CERT_FILE
# (the shell engine's net.tls.cabundle; openssl's own default store reads it too)
test_https_ca_bundle_from_the_environment() {
    need_https && return 0
    for e in $(engines); do
        CURL_CA_BUNDLE=$PWD/ca.pem; run "cmd.curl --tls $e '$(s /final)'"; unset CURL_CA_BUNDLE
        assert_eq 0 "$RC" "$e: $ERR"; assert_eq final "$OUTL" "$e: \$CURL_CA_BUNDLE"
        CURL_CA_BUNDLE=$PWD/other.pem; run "cmd.curl -s --tls $e '$(s /final)'"; unset CURL_CA_BUNDLE
        assert_eq 60 "$RC" "$e: a wrong \$CURL_CA_BUNDLE"
        CURL_CA_BUNDLE=$PWD/other.pem; run "cmd.curl -k --tls $e '$(s /final)'"; unset CURL_CA_BUNDLE
        assert_eq 0 "$RC" "$e: -k with a wrong \$CURL_CA_BUNDLE"
        export SSL_CERT_FILE=$PWD/ca.pem; run "cmd.curl --tls $e '$(s /final)'"; unset SSL_CERT_FILE   # exported: openssl reads it
        assert_eq 0 "$RC" "$e: $ERR"; assert_eq final "$OUTL" "$e: \$SSL_CERT_FILE"
    done
    CURL_CA_BUNDLE=$PWD/ca.pem; run "cmd.curl '$(s /final)'"; unset CURL_CA_BUNDLE
    assert_eq final "$OUTL" "the default engine, \$CURL_CA_BUNDLE"
    CURL_CA_BUNDLE=/nonexistent; run "cmd.curl '$(s /final)'"; unset CURL_CA_BUNDLE
    assert_eq 77 "$RC"; assert_contains "$ERR" 'cannot read the CA bundle /nonexistent'
}
# HTTPS --proxy: the shell engine makes the CONNECT itself, as an external client does, so a proxy
# needs no --tls ext and no relay tool
test_https_shell_engine_through_proxy() {
    shell_tls || return 0
    need_https && return 0
    skip_if_busy "the proxy fixture closes a tunnel idle for 15 s, and the shell TLS engine can be slower" && return 0
    net_fixture connect_proxy || { fail 'no CONNECT proxy fixture'; return; }
    run "cmd.curl -sS --cacert ca.pem --proxy 'http://127.0.0.1:$NET_PORT' '$(s /final)'"
    assert_eq 0 "$RC" "$ERR"; assert_eq final "$OUTL"
}
# redirects, -w, -i, -I, -D, -f, -o, a POST, a cookie and a jar over HTTPS
test_https_requests() {
    need_https && return 0
    for e in $(engines); do
        run "cmd.curl -sL --tls $e --cacert ca.pem -w ' %{http_code} %{url_effective}' '$(s /redirect)'"
        assert_eq "final
 200 $(s /final)" "$OUT" "$e"
        run "cmd.curl -i --tls $e --cacert ca.pem '$(s /final)'"; assert_contains "$OUT" 'HTTP/1.1 200' "$e"
        run "cmd.curl -I --tls $e --cacert ca.pem '$(s /)'"; assert_contains "$OUT" 'Content-Length: 26' "$e: -I"
        run "cmd.curl -s --tls $e --cacert ca.pem -D h -o b '$(s /final)'"; assert_contains "$(cat h)" 'HTTP/1.1 200' "$e: -D"; assert_eq final "$(cat b)" "$e: -o"
        run "cmd.curl -sf --tls $e --cacert ca.pem '$(s /status/404)'"; assert_eq 22 "$RC" "$e: -f"
        run "cmd.curl --tls $e --cacert ca.pem -d a=1 -b c=2 '$(s /echo)'"
        assert_contains "$OUT" 'method=POST' "$e"; assert_contains "$OUT" 'body=a=1' "$e"; assert_contains "$OUT" 'cookie=c=2' "$e"
        run "cmd.curl -s --tls $e --cacert ca.pem -c jar -o /dev/null '$(s /cookies/set)'"; assert_contains "$(cat jar)" "$(printf 'secure\tyes')" "$e: a Secure cookie over https"
        run "cmd.curl --tls $e --cacert ca.pem '$(s /chunked)'"; assert_eq chunked-body "$OUTL" "$e: chunked"
    done
}
# time limits: ext keeps them (curl's 28 when one runs out); the shell engine has none, so the
# default, the shell engine, refuses them (43), as --tls shell does
test_https_time_limits() {
    need_https && return 0
    run "cmd.curl --tls ext --connect-timeout 3 --max-time 5 --cacert ca.pem '$(s /final)'"; assert_eq 0 "$RC" "$ERR"; assert_eq final "$OUTL"
    run "cmd.curl --tls ext --max-time 0.2 --cacert ca.pem '$(s /delay)'"; assert_eq 28 "$RC"; assert_contains "$ERR" 'no response within 0.2 seconds'
    run "cmd.curl --connect-timeout 3 --max-time 5 --cacert ca.pem '$(s /final)'"; assert_eq 43 "$RC" "the default engine, shell: time limits need --tls ext"
    assert_contains "$ERR" 'timeouts are not supported by the shell TLS engine'
    if shell_tls; then
        run "cmd.curl --tls shell --max-time 5 --cacert ca.pem '$(s /final)'"; assert_eq 43 "$RC" 'a request the client cannot make'; assert_contains "$ERR" 'timeouts are not supported by the shell TLS engine'
    fi
}
# a connect time limit over ext, against a server that accepts and never answers: curl's 28
test_https_connect_timeout() {
    net_have_python && have_openssl || { skip_on "$TEST_SHELL" "openssl and python3 are needed" && return 0; }
    net_fixture stall || { fail 'no fixture'; return; }
    run "cmd.curl -k --tls ext --connect-timeout 0.5 'https://127.0.0.1:$NET_PORT/'"
    assert_eq 28 "$RC"; assert_contains "$ERR" 'timed out after 0.5 seconds'
}
test_https_refused() {
    for e in $(engines); do
        run "cmd.curl -sS -k --tls $e https://127.0.0.1:1/"; assert_eq 7 "$RC" "$e"; assert_contains "$ERR" 'failed to connect to 127.0.0.1:1' "$e"
    done
}
# macOS's system TLS client is LibreSSL: it has no -verify_hostname, so a kept connection
# (net.tls.extopen, which net.http.requests uses) cannot check the certificate's host name.  It is
# refused (curl's 35) rather than left unchecked; -k, which checks nothing, still works.
test_https_libressl() {
    case $(/usr/bin/openssl version 2>/dev/null) in LibreSSL*) ;; *) skip_on "$TEST_SHELL" "/usr/bin/openssl is not LibreSSL" && return 0 ;; esac
    need_https && return 0
    __t_path=$PATH; PATH=/usr/bin:$PATH
    run "cmd.curl -sS --tls ext --cacert ca.pem '$(s /final)'"; set -- "$RC" "$ERR"
    run "cmd.curl -sS --tls ext -k '$(s /final)'"; set -- "$@" "$RC" "$OUTL"
    PATH=$__t_path
    assert_eq 35 "$1" 'refused'; assert_contains "$2" 'cannot check the host name'
    assert_eq 0 "$3" '-k'; assert_eq final "$4"
}
# no ext TLS client: https needs one where the shell engine does not run (sh), or when asked for; elsewhere
# the default is the shell engine.  PATH is a directory of everything in /usr/bin and /bin but the ext TLS
# clients, openssl and gnutls-cli (nothing else: where /bin is /usr/bin, as on Ubuntu, a PATH ending in
# /bin would still find them)
test_https_without_ext() {
    need_https && return 0
    mkdir nossl && ln -s /usr/bin/* /bin/* nossl/ 2>/dev/null; rm -f nossl/openssl nossl/gnutls-cli
    __t_path=$PATH; PATH=$PWD/nossl
    run "cmd.curl -sS --tls ext -k '$(s /final)'"; set -- "$RC" "$ERR"
    run "cmd.curl -sS --cacert ca.pem '$(s /final)'"; set -- "$@" "$RC" "$ERR" "$OUTL"
    PATH=$__t_path
    assert_eq 4 "$1" "--tls ext: curl's 4, not built in"; assert_contains "$2" 'the ext TLS engine is required for https'
    if shell_tls; then
        assert_eq 0 "$3" "the default, the shell engine: $4"; assert_eq final "$5"
    else
        assert_eq 4 "$3" "the default, ext"; assert_contains "$4" 'the ext TLS engine is required for https'
    fi
}
test_https_shell_engine_elsewhere() {
    shell_tls && { skip_on "$TEST_SHELL" "the shell TLS engine runs in this shell (the other https tests use it)"; return 0; }
    run "cmd.curl --tls shell -k https://localhost:1/"; assert_eq 4 "$RC"; assert_contains "$ERR" 'the shell TLS engine is not available in this shell'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        dash|bash3) _budget=250000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 3 "cmd.curl -s -o /dev/null "$(u /)""
}
