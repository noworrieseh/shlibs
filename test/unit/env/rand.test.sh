# import: env.rand

test_prints_a_number_in_range() {
    run 'env.rand'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]+$'
    [ "$OUTL" -le 32767 ] || fail "expected at most 32767, got $OUTL"
}

test_outvar_stays_in_range() {
    _i=0
    while [ "$_i" -lt 300 ]; do
        env.rand _r
        case $_r in ''|*[!0-9]*) fail "not a number: '$_r'"; return ;; esac
        [ "$_r" -le 32767 ] || { fail "out of range: $_r"; return; }
        _i=$((_i + 1))
    done
}

test_outvar_values_vary() {
    env.rand _a; env.rand _b; env.rand _c; env.rand _d
    [ "$_a$_b$_c" != "$_b$_c$_d" ] || fail "four identical draws: $_a"
}

test_print_mode_values_vary() {
    # each $(...) is a subshell: zsh must reseed there or every call prints the same number
    _a=$(env.rand); _b=$(env.rand); _c=$(env.rand); _d=$(env.rand)
    [ "$_a$_b$_c" != "$_b$_c$_d" ] || fail "four identical draws: $_a"
}

test_bad_outvar() {
    assert_rc 2 'env.rand 1bad'
    assert_rc 2 'env.rand "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 500 'env.rand v'
}
