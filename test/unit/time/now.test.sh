# import: time.now

test_prints_microseconds() {
    run 'time.now'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{16,}$'
}

test_into_variable() {
    time.now t
    assert_match "$t" '^[0-9]{16,}$'
}

test_agrees_with_date() {
    time.now t
    _s=$(date +%s)
    _d=$(( _s - t / 1000000 ))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "time.now says $t, date +%s says $_s"
}

test_has_sub_second_resolution() {
    time.now a
    _i=0
    while [ "$_i" -lt 1000 ]; do
        time.now b
        [ "$b" != "$a" ] && break
        _i=$((_i + 1))
    done
    [ "$b" -gt "$a" ] || fail "the clock did not move in 1000 readings ($a)"
    [ $(( b - a )) -lt 1000000 ] || fail "first tick was $(( b - a )) us: whole seconds only?"
}

test_never_goes_back() {
    time.now a; time.now b; time.now c
    [ "$a" -le "$b" ] && [ "$b" -le "$c" ] || fail "readings went back: $a $b $c"
}

test_bad_variable_name() {
    assert_rc 2 'time.now 1bad'
    assert_rc 2 'time.now "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=25000 ;;  # portable default: one perl process per call (about 6 ms on macOS)
        *) _budget=50 ;;         # a clock variable, no process
    esac
    assert_perf "$_budget" 20 'time.now t'
}
