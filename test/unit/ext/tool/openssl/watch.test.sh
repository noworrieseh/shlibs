# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.openssl.watch

test_no_sign_of_a_handshake_creates_the_flag_and_kills_the_pid() {
    sleep 30 &
    _victim=$!
    t_track "$_victim"
    printf 'connect: Connection refused\n' > "$TEST_DIR/c.err"
    ( ext.tool.openssl.watch 0.2 "$TEST_DIR/c" "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    [ -e "$TEST_DIR/flag" ] || fail "no flag"
    [ ! -e "$TEST_DIR/flag.sleep" ] || fail "sleep file remains"
    wait "$_victim" 2>/dev/null; _rc=$?
    [ "$_rc" -gt 128 ] || fail "victim not killed (status $_rc)"
}

test_a_handshake_line_does_nothing() {
    for _l in 'depth=0 CN = x' 'verify return:1' 'verify error:num=18' \
              '- Certificate type: X.509' '- Handshake was completed' '*** Fatal error: Error in the certificate.'; do
        sleep 30 &
        _victim=$!
        t_track "$_victim"
        printf 'noise\n%s\n' "$_l" > "$TEST_DIR/h.err"
        rm -f "$TEST_DIR/flag2"
        ( ext.tool.openssl.watch 0.1 "$TEST_DIR/h" "$TEST_DIR/flag2" "$_victim" ) >/dev/null 2>&1 &
        _wd=$!
        t_track "$_wd"
        wait "$_wd" 2>/dev/null
        [ ! -e "$TEST_DIR/flag2" ] || fail "flag created although '$_l' shows a handshake"
        kill -0 "$_victim" 2>/dev/null || fail "victim killed although '$_l' shows a handshake"
        kill "$_victim" 2>/dev/null
        wait "$_victim" 2>/dev/null
    done
}

test_status_2_for_a_wrong_argument_count_and_1_without_sh() {
    ext.tool.openssl.watch; _a=$?
    ext.tool.openssl.watch 1 p f; _b=$?
    ext.tool.openssl.watch 1 p f 1 d extra; _c=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.openssl.watch 1 p f 1; _d=$?
    PATH=$_p
    assert_eq 2221 "$_a$_b$_c$_d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.tool.openssl.watch 1 p f'
}
