# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.wget
# import: data.map
# import: data.array
# import: fs.file.mtime
# import: net.tcp.tool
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

# cmd.wget emulates a binary: a call leaves none of its variables, maps or arrays behind
test_no_state_between_calls() {
    need && return 0
    cmd.wget -q --header='X-A: 1' -O out "$(u /echo)"; assert_eq 0 $?
    for v in __cmd_wget_url __cmd_wget_agent __cmd_wget_n __cmd_wget_i __cmd_wget_h __cmd_wget_rc __cmd_wget_c __cmd_wget_k __cmd_wget_ty; do
        eval "[ -z \"\${$v+x}\" ]" || fail "$v is still set"
    done
    for m in __cmd_wget_args __cmd_wget_args_TYPE __cmd_wget_opts __cmd_wget_res __cmd_wget_spec; do run "data.map.ismap $m"; assert_ne 0 "$RC" "$m is gone"; done
    for a in __cmd_wget_hdrs __cmd_wget_args_NAMES __cmd_wget_so __cmd_wget_vals; do run "data.array.isarray $a"; assert_ne 0 "$RC" "$a is gone"; done
}
test_help_and_version() { run "cmd.wget --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.wget'; run "cmd.wget --version"; assert_contains "$OUT" 'cmd.wget 1.0'; }
# --help and --version win over a bad value, as in curl
test_help_and_version_come_first() {
    run "cmd.wget --help -O '' http://x/"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.wget'
    run "cmd.wget -T abc --version"; assert_eq 0 "$RC"; assert_contains "$OUT" 'cmd.wget 1.0'
    run "cmd.wget --tls=gnutls --help"; assert_eq 0 "$RC"; assert_contains "$OUT" 'Usage: cmd.wget'
}
# a header or user agent holding a carriage return or a newline is refused before anything is sent
test_line_breaks_refused() {
    cr=$(printf '\r')
    run "cmd.wget --header 'X-A: a${cr}b' http://127.0.0.1:1/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'header values cannot contain line breaks'
    run "cmd.wget --header 'X-A: a
b' http://127.0.0.1:1/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'header values cannot contain line breaks'
    run "cmd.wget -U 'agent${cr}x' http://127.0.0.1:1/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'user agent cannot contain line breaks'
}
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
    run "cmd.wget --max-redirect=2 '$(u /redirect/loop)'"; assert_eq 1 "$RC"; assert_contains "$ERR" 'exceeded 2 redirects'   # net.http.requests' message
}
test_http_error_status() { need && return 0; run "cmd.wget '$(u /status/404)'"; assert_eq 8 "$RC"; assert_eq 'not found' "$(cat 404)"; }
test_quiet_and_server_response() {
    need && return 0
    run "cmd.wget '$(u /final)'"; assert_contains "$ERR" "'./final' saved [6]"
    run "cmd.wget -q -S '$(u /final)'"; assert_contains "$ERR" 'HTTP/1.1 200'; case $ERR in *saved*) fail 'quiet printed a message' ;; esac
}
test_agent_and_header() { need && return 0; cmd.wget -q -O e -U ua/3 --header='X-Test: 7' --header 'Authorization: Basic eA==' "$(u /echo)"; assert_contains "$(cat e)" 'user-agent=ua/3'; assert_contains "$(cat e)" 'x-test=7'; assert_contains "$(cat e)" 'authorization=Basic eA=='; }
files() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | tr '\n' ' '); }

# the /site/ tree of test/support/http_server.py: robots.txt disallows /site/private/, /site/missing.html
# is a 404, /site/go redirects to /site/target.html, and every file has the same Last-Modified time
test_recursive_no_parent_no_host_cut_dirs() {
    need && return 0
    run "cmd.wget -q --recursive --no-parent --no-host-directories --cut-dirs=1 -P out '$(u /site/)'"
    assert_eq 8 "$RC" "the 404 gives 8, as wget does"
    assert_eq 'a.html a.html?v=1 index.html pic.png robots.txt sub/deep.html sub/deeper.txt sub/index.html target.html ' "$(files out)"
    assert_eq '' "$ERR" "-q"
}
test_short_forms_and_level() {
    need && return 0
    cmd.wget -q -r -np -nH -l 1 -P out "$(u /site/)"
    assert_eq 'robots.txt site/a.html site/a.html?v=1 site/index.html site/pic.png site/sub/index.html site/target.html ' "$(files out)"
}
test_mirror_and_update() {
    need && return 0
    run "cmd.wget -m -np -P out '$(u /site/sub/)'"
    assert_eq 0 "$RC"
    h=127.0.0.1:$HTTP_PORT
    assert_eq "$h/robots.txt $h/site/sub/deep.html $h/site/sub/deeper.txt $h/site/sub/index.html " "$(files out)"
    assert_contains "$ERR" "cmd.wget: 'out/$h/site/sub/deeper.txt' saved [11]"
    assert_contains "$ERR" 'downloaded 3 files, 0 not modified'
    fs.file.mtime "out/$h/site/sub/deeper.txt" m; assert_eq 784111777 "$m" "the server's time"
    run "cmd.wget -m -np -P out '$(u /site/sub/)'"
    assert_eq 0 "$RC"; assert_contains "$ERR" 'downloaded 0 files, 3 not modified'
}
test_robots_off() {
    need && return 0
    cmd.wget -q -r -l 1 -np -nH --cut-dirs=1 -e robots=off -P out "$(u /site/)"
    assert_eq 'a.html a.html?v=1 index.html pic.png private/p.html sub/index.html target.html ' "$(files out)"
}
test_timestamping_one_file() {
    need && return 0
    cmd.wget -q -N "$(u /site/sub/deeper.txt)"; fs.file.mtime deeper.txt m; assert_eq 784111777 "$m"
    run "cmd.wget -N '$(u /site/sub/deeper.txt)'"; assert_eq 0 "$RC"; assert_contains "$ERR" "not modified on server"
    cmd.wget -q "$(u /site/sub/deeper.txt)"; fs.file.mtime deeper.txt m; assert_eq 784111777 "$m" "Last-Modified is kept without -N too"
}
test_recursive_errors() {
    run "cmd.wget -r -O x http://h/"; assert_eq 2 "$RC"; assert_contains "$ERR" '-O cannot be used'
    run "cmd.wget -r -S http://h/"; assert_eq 2 "$RC"
    run "cmd.wget -l many -r http://h/"; assert_eq 2 "$RC"
    run "cmd.wget --cut-dirs=-1 -r http://h/"; assert_eq 2 "$RC"
    run "cmd.wget -e foo=bar -r http://h/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'only robots=on|off'
    run "cmd.wget -q -r -e robots=off http://127.0.0.1:1/"; assert_eq 4 "$RC" "no response: a network failure"
}
test_argument_validation() {
    run "cmd.wget"; assert_eq 2 "$RC"
    run "cmd.wget -x http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unknown option: -x'
    run "cmd.wget -nv http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'unsupported option: -nv'
    run "cmd.wget -O '' http://x/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --output-document: blank argument'
    run "cmd.wget http://a/ http://b/"; assert_eq 2 "$RC"
    run "cmd.wget --max-redirect=x http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --header=nocolon http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --header= http://a/"; assert_eq 2 "$RC"
    run "cmd.wget -P '' http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --proxy http://a/"; assert_eq 2 "$RC" "--proxy takes the URL as its value: no URL left"
    run "cmd.wget --tls=gnutls http://a/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --tls: expected one of shell, ext'
    run "cmd.wget -l many -r http://a/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option --level:'
    run "cmd.wget -nHv http://a/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'option -n: unsupported option: -nHv'
    run "cmd.wget -n '' http://a/"; assert_eq 2 "$RC"
    run "cmd.wget --ca-certificate=/nonexistent http://a/"; assert_eq 2 "$RC"
}

# -T and --max-time: /delay answers after 0.5 s
test_timeouts() {
    need && return 0
    run "cmd.wget --max-time=0.2 '$(u /delay)'"; assert_eq 4 "$RC"; assert_contains "$ERR" 'no response within 0.2 seconds'   # net.http.requests' message
    cmd.wget -q -T 3 --max-time 5 "$(u /delay)"; assert_eq 0 $?; assert_eq delayed "$(cat delay)"
    run "cmd.wget --timeout=x http://a/"; assert_eq 2 "$RC"; assert_contains "$ERR" 'non-negative number'
    run "cmd.wget --max-time=-1 http://a/"; assert_eq 2 "$RC"
}
# --proxy: the test server answers an absolute target itself, so it can stand in for a proxy
test_proxy() {
    need && return 0
    cmd.wget -q --proxy "127.0.0.1:$HTTP_PORT" -O e http://example.invalid/echo
    assert_eq 0 $?; assert_contains "$(cat e)" 'target=http://example.invalid/echo'
}
# -e: robots=on after robots=off turns it back on (the -e commands in order)
test_robots_on() {
    need && return 0
    cmd.wget -q -r -l 1 -np -nH --cut-dirs=1 -e robots=off -e robots=on -P out "$(u /site/)"
    case $(files out) in *private*) fail 'robots.txt was not obeyed' ;; esac
    assert_contains "$(files out)" 'robots.txt'
}
# HTTPS with the ext engine (secondary to the shell engine, below): --ca-certificate, a wrong CA, --no-check-certificate
need_https() {
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed for the test server"; return 0; }
    net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
    need_tcp && return 0
    make_certs && https_server leaf.pem leaf.key && return 1
    skip_on "$TEST_SHELL" "the https test server could not start"; return 0
}
s() { printf 'https://localhost:%s%s' "$HTTPS_PORT" "$1"; }
# test/support/http_server.py closes without a TLS close_notify (OpenSSL 3's s_client called that an
# error until net.tls.ext passed -ignore_unexpected_eof)
test_https_ext() {
    need_https && return 0
    cmd.wget -q --tls=ext --ca-certificate=ca.pem -O a "$(s /final)"; assert_eq 0 $?; assert_eq final "$(cat a)"
    run "cmd.wget -q --tls ext --ca-certificate other.pem -O b '$(s /final)'"; assert_eq 5 "$RC" "a CA that did not sign the server's certificate"
    cmd.wget -q --tls=ext --no-check-certificate -O c "$(s /final)"; assert_eq 0 $?; assert_eq final "$(cat c)"
    cmd.wget -q --tls=ext -O d "$(s /final)"; assert_eq 5 $? "--tls=ext, no CA bundle: the system's, which does not have the test CA"
}
# --tls=shell (lib/net/tls, TLS 1.3 in shell code): the main HTTPS engine, and the default where it runs.
# It runs in bash (3.2 included), zsh and dash/sh; the other shells say so.  One server and one set of
# certificates for each test (make_certs).
shell_tls() { case $TEST_SHELL in bash|bash3|zsh|dash|ksh) return 0 ;; *) return 1 ;; esac; }
test_shell_tls_other_shells() {
    shell_tls && return 0
    run "cmd.wget --tls=shell --no-check-certificate https://localhost:1/"
    assert_eq 4 "$RC" "no TLS engine: a network failure"; assert_contains "$ERR" 'the shell TLS engine is not available in this shell'
}
test_shell_tls_ca_certificate() {
    shell_tls || return 0
    need_https && return 0
    cmd.wget -q --tls=shell --ca-certificate=ca.pem -O a "$(s /final)"; assert_eq 0 $?; assert_eq final "$(cat a)"
    run "cmd.wget -q --tls shell --ca-certificate other.pem -O b '$(s /final)'"
    assert_eq 5 "$RC" "a CA that did not sign the server's certificate"; assert_no_file b
}
test_shell_tls_no_check_certificate() {
    shell_tls || return 0
    need_https && return 0
    cmd.wget -q --tls=shell --no-check-certificate -O a "$(s /final)"; assert_eq 0 $?; assert_eq final "$(cat a)"
}
# no --ca-certificate: $SSL_CERT_FILE is the bundle (and a wrong one fails)
test_shell_tls_ssl_cert_file() {
    shell_tls || return 0
    need_https && return 0
    SSL_CERT_FILE=$PWD/ca.pem cmd.wget -q --tls=shell -O a "$(s /final)"; assert_eq 0 $?; assert_eq final "$(cat a)"
    SSL_CERT_FILE=$PWD/other.pem run "cmd.wget -q --tls=shell -O b '$(s /final)'"; assert_eq 5 "$RC" "the wrong bundle"
}
# a redirect, -S, -N and the default file name over one HTTPS engine
test_shell_tls_single_document() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.wget -S --tls=shell --ca-certificate=ca.pem '$(s /redirect)'"
    assert_eq 0 "$RC"; assert_eq final "$(cat final)"; assert_contains "$ERR" 'HTTP/1.1 200'
    run "cmd.wget -N --tls=shell --ca-certificate=ca.pem '$(s /site/sub/deeper.txt)'"; assert_eq 0 "$RC"
    run "cmd.wget -N --tls=shell --ca-certificate=ca.pem '$(s /site/sub/deeper.txt)'"
    assert_eq 0 "$RC"; assert_contains "$ERR" 'not modified on server'
    run "cmd.wget -q --tls=shell --ca-certificate=ca.pem '$(s /status/404)'"; assert_eq 8 "$RC"
}
# -m over HTTPS: wget passes the engine and the CA bundle on to net.http.requests.crawl
test_shell_tls_mirror() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.wget -q -m -np -nH --cut-dirs=2 --tls=shell --ca-certificate=ca.pem -P out '$(s /site/sub/)'"
    assert_eq 0 "$RC"; assert_eq 'deep.html deeper.txt index.html robots.txt ' "$(files out)"
    run "cmd.wget -q -m -np --tls=shell --ca-certificate=other.pem -P bad '$(s /site/sub/)'"
    assert_eq 5 "$RC" "the wrong CA"
}

# HTTPS --proxy: the shell engine makes the CONNECT itself, as an external client does, so a proxy
# needs no --tls ext and no relay tool
test_shell_tls_through_proxy() {
    shell_tls || return 0
    need_https && return 0
    skip_if_busy "the proxy fixture closes a tunnel idle for 15 s, and the shell TLS engine can be slower" && return 0
    net_fixture connect_proxy || { fail 'no CONNECT proxy fixture'; return; }
    cmd.wget -q --ca-certificate=ca.pem --proxy="http://127.0.0.1:$NET_PORT" -O a "$(s /final)"
    assert_eq 0 $?
    assert_eq final "$(cat a)"
}

# wget's statuses: 3 a file that cannot be written, 4 a network failure, 7 a malformed response, 1
# anything else that is not an HTTP error or a usage error; with -r, the lowest status other than 0
# and 1 wins
test_exit_statuses() {
    need_tcp && return 0
    run "cmd.wget -q http://127.0.0.1:1/"; assert_eq 4 "$RC" "connection refused"
    run "cmd.wget -q nope"; assert_eq 1 "$RC" "an invalid URL"
    run "cmd.wget -q ftp://x/"; assert_eq 1 "$RC" "an unsupported scheme"
    need && return 0
    run "cmd.wget -q -O /nonexistent/dir/f '$(u /final)'"; assert_eq 3 "$RC" "a directory that cannot be created"
    mkdir ro; chmod 555 ro
    run "cmd.wget -q -O ro/f '$(u /final)'"; assert_eq 3 "$RC" "a file that cannot be written"
    chmod 755 ro
    run "cmd.wget -q '$(u /close)'"; assert_eq 4 "$RC" "an empty response"
    run "cmd.wget -q '$(u /malformed-status)'"; assert_eq 7 "$RC" "a malformed status line"
    run "cmd.wget -q '$(u /bad-chunk)'"; assert_eq 7 "$RC" "a malformed chunked body"
    run "cmd.wget -q -r -l 1 -np -P /nonexistent/dir '$(u /site/)'"; assert_eq 3 "$RC" "-r: nothing can be saved, and a 404 (8): 3 wins"
}
# the HTTPS tests below are skipped where python3 has no TLS 1.3; check the error-kind mapping here too
test_error_kind_statuses() {
    __cmd_wget_status SSLError verify 'certificate has expired'; assert_eq 5 "$__cmd_wget_code"
    __cmd_wget_status SSLError '' 'the shell TLS engine found no CA bundle: give a CA file (-C) or -k'; assert_eq 5 "$__cmd_wget_code"
    __cmd_wget_status SSLError handshake 'malformed ServerHello'; assert_eq 4 "$__cmd_wget_code" 'a handshake error is a network failure'
    __cmd_wget_status ConnectionError recv 'malformed response: bad status line'; assert_eq 7 "$__cmd_wget_code"
    __cmd_wget_status ConnectionError connect 'failed to connect to 127.0.0.1:1'; assert_eq 4 "$__cmd_wget_code"
    __cmd_wget_status Timeout '' 'no response within 0.2 seconds from 127.0.0.1:1'; assert_eq 4 "$__cmd_wget_code"
    __cmd_wget_status OSError cafile 'cannot read the CA bundle x'; assert_eq 5 "$__cmd_wget_code"
    __cmd_wget_status InvalidURL '' 'invalid URL: nope'; assert_eq 1 "$__cmd_wget_code"
    __cmd_wget_status TooManyRedirects '' 'exceeded 2 redirects'; assert_eq 1 "$__cmd_wget_code"
    unset __cmd_wget_code __cmd_wget_lc
}
# the shell engine is the default: an HTTPS proxy uses ext.tcp.forward, but a time limit still needs
# --tls ext, as in curl
test_https_time_limit_needs_ext() {
    run "cmd.wget --max-time=0.2 https://example.invalid/"
    assert_eq 1 "$RC"; assert_contains "$ERR" 'timeouts are not supported by the shell TLS engine'
}
# a crawl with a 404 and a certificate failure: 5 beats 8 (the lowest wins)
test_shell_tls_mirror_status_precedence() {
    shell_tls || return 0
    need_https && return 0
    run "cmd.wget -q -r -l 1 -np --tls=shell --ca-certificate=other.pem -P p '$(s /site/)'"
    assert_eq 5 "$RC" "the certificate check fails, and /site/missing.html is a 404"
}

# docopt parses the options: the last of a repeated option wins, values may be attached, bundles,
# -n takes letters as in wget, -l wins over -m, a caller's docopt.var does not matter
test_docopt_command_line() {
    need && return 0
    cmd.wget -q -O a -O b "$(u /final)"; assert_eq final "$(cat b)"; [ ! -e a ] || fail '-O a was used'
    cmd.wget -qOc "$(u /final)"; assert_eq final "$(cat c)"
    cmd.wget "$(u /final)" -q --output-document d; assert_eq final "$(cat d)" "options after the URL"
    cmd.wget -q -rnHp -l 1 --cut-dirs 1 -P out "$(u /site/sub/)"
    assert_eq 'robots.txt sub/deep.html sub/index.html ' "$(files out)" "-l 1: not deeper.txt"
    run "cmd.wget -q -m -l 1 -np -P m '$(u /site/)'"; assert_eq 8 "$RC"
    h=127.0.0.1:$HTTP_PORT
    assert_eq "$h/robots.txt $h/site/a.html $h/site/a.html?v=1 $h/site/index.html $h/site/pic.png $h/site/sub/index.html $h/site/target.html " "$(files m)" "-l 1 with -m"
    setting.set docopt.var NOTWGET; run "cmd.wget --version"; setting.set docopt.var
    assert_contains "$OUT" 'cmd.wget 1.0'
    run "cmd.wget -h"; assert_eq 0 "$RC"; assert_contains "$OUT" '--no-host-directories'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        dash|bash3) _budget=250000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 3 "cmd.wget -q -O /dev/null "$(u /)""
}
