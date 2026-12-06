# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: rand.random

# _draws N 'ARGS'   N draws of rand.random ARGS into _lo/_hi (smallest and largest seen); fails on a bad status
_draws() {
    _lo= _hi= _n=0
    while [ "$_n" -lt "$1" ]; do
        eval "rand.random $2 _v" || { fail "rand.random $2 failed"; return 1; }
        if [ -z "$_lo" ] || [ "$_v" -lt "$_lo" ]; then _lo=$_v; fi
        if [ -z "$_hi" ] || [ "$_v" -gt "$_hi" ]; then _hi=$_v; fi
        _n=$((_n + 1))
    done
}

test_default_range() {
    _draws 50 ''
    [ "$_lo" -ge 0 ] && [ "$_hi" -le 1073741823 ] || fail "out of range: $_lo..$_hi"
    [ "$_hi" -gt 32767 ] || fail "50 draws all at most 32767: only 15 bits used?"
}

test_max_only() {
    _draws 200 '3'
    assert_eq 0 "$_lo"
    assert_eq 3 "$_hi"
}

test_dice_hit_every_face() {
    _seen=
    _n=0
    while [ "$_n" -lt 600 ]; do
        rand.random 1 6 _v
        case $_seen in *"<$_v>"*) ;; *) _seen="$_seen<$_v>" ;; esac
        _n=$((_n + 1))
    done
    for _f in 1 2 3 4 5 6; do
        assert_contains "$_seen" "<$_f>"
    done
    case $_seen in *"<0>"*|*"<7>"*) fail "outside 1..6: $_seen" ;; esac
}

test_negative_range() {
    _draws 200 '-2 1'
    assert_eq -2 "$_lo"
    assert_eq 1 "$_hi"
}

test_single_value() {
    assert_out 5 'rand.random 5 5'
    assert_out -7 'rand.random -7 -7'
    assert_out 0 'rand.random 0'
}

test_leading_zeros_are_decimal() {
    _draws 100 '08 09'
    assert_eq 8 "$_lo"
    assert_eq 9 "$_hi"
}

test_wide_ranges() {
    # 3 and 4 draws of 15 bits
    _draws 20 '0 35184372088831'
    [ "$_lo" -ge 0 ] && [ "$_hi" -le 35184372088831 ] || fail "out of range: $_lo..$_hi"
    # span 2^60 - 2, the widest an 18-digit pair allows below the 2^60 limit
    _draws 20 '-999999999999999999 152921504606846975'
    [ "$_lo" -ge -999999999999999999 ] && [ "$_hi" -le 152921504606846975 ] || fail "out of range: $_lo..$_hi"
    [ $(( _hi - _lo )) -gt 35184372088831 ] || fail "20 draws within 2^45 of each other: only 45 bits used?"
}

test_print_mode() {
    run 'rand.random 10 20'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]+$'
    [ "$OUTL" -ge 10 ] && [ "$OUTL" -le 20 ] || fail "out of range: $OUTL"
}

test_empty_outvar_prints() {
    run 'rand.random 1 1 ""'
    assert_eq 1 "$OUTL"
}

test_usage_errors() {
    assert_rc 2 'rand.random 5 1'                          # MIN > MAX
    assert_rc 2 'rand.random -500000000000000000 700000000000000000'   # wider than 2^60
    assert_rc 2 'rand.random x 5'                          # bad MIN
    assert_rc 2 'rand.random x 5 _v'
    assert_rc 2 'rand.random 1 2 3 _v'                     # too many
    assert_rc 2 'rand.random 1 6 1bad'                     # bad OUTVAR
    assert_rc 2 'rand.random 1234567890123456789'          # 19 digits
}

test_does_not_leak_globals() {
    rand.random 1 6 _v
    assert_empty "${__rand_random_lo:-}${__rand_random_span:-}${__rand_random_r:-}${__rand_random_var:-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'rand.random 1 100 v'
}
