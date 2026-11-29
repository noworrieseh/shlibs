# import: ext.tls.watch

test_status_2_and_no_exec_for_bad_arguments() {
    ext.tls.watch; _a=$?
    ext.tls.watch x p f 1; _b=$?
    ext.tls.watch 1 p f x; _c=$?
    ext.tls.watch 1 p f; _d=$?
    ext.tls.watch 1 p f 1 extra; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

test_no_sign_of_a_handshake_creates_the_flag_and_kills_the_pid() {
    sleep 30 &
    _victim=$!
    t_track "$_victim"
    printf 'connect: Connection refused\n' > "$TEST_DIR/c.err"
    ( ext.tls.watch 0.2 "$TEST_DIR/c" "$TEST_DIR/flag" "$_victim" ) >/dev/null 2>&1 &
    _wd=$!
    t_track "$_wd"
    wait "$_wd" 2>/dev/null
    [ -e "$TEST_DIR/flag" ] || fail "no flag"
    wait "$_victim" 2>/dev/null; _rc=$?
    [ "$_rc" -gt 128 ] || fail "victim not killed (status $_rc)"
}

test_no_client_is_status_3_without_exec() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tls.watch 1 p f 1; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.tls.watch x p f 1'
}
