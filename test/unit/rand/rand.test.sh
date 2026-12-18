# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: rand.rand

test_prints_a_number_in_range() {
    run 'rand.rand'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]+$'
    [ "$OUTL" -le 32767 ] || fail "expected at most 32767, got $OUTL"
}

test_outvar_stays_in_range() {
    _i=0
    while [ "$_i" -lt 300 ]; do
        rand.rand _r
        case $_r in ''|*[!0-9]*) fail "not a number: '$_r'"; return ;; esac
        [ "$_r" -le 32767 ] || { fail "out of range: $_r"; return; }
        _i=$((_i + 1))
    done
}

test_outvar_values_vary() {
    rand.rand _a; rand.rand _b; rand.rand _c; rand.rand _d
    [ "$_a$_b$_c" != "$_b$_c$_d" ] || fail "four identical draws: $_a"
}

test_print_mode_values_vary() {
    skip_on "dash" "the emulated default seeds each subshell identically" && return 0
    # each $(...) is a subshell: zsh must reseed there or every call prints the same number
    _a=$(rand.rand); _b=$(rand.rand); _c=$(rand.rand); _d=$(rand.rand)
    [ "$_a$_b$_c" != "$_b$_c$_d" ] || fail "four identical draws: $_a"
}

test_seed_falls_back_to_zero_when_no_tool_can_read_the_time() {
    skip_on "bash zsh" "bash and zsh have their own \$RANDOM" && return 0
    [ "${RANDOM:-}" != "${RANDOM:-}" ] && return 0   # ksh and busybox ash use their own $RANDOM
    unset __rand_rand_state
    _p=$PATH; PATH=/nonexistent
    rand.rand _r; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    case $_r in ''|*[!0-9]*) fail "not a number: '$_r'" ;; esac
}

test_bad_outvar() {
    assert_rc 2 'rand.rand 1bad'
    assert_rc 2 'rand.rand "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 500 'rand.rand v'
}
