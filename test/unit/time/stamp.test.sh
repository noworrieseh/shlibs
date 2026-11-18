# import: time.stamp

# shells with a process-free clock and a fraction: bash 5 (bash, not bash3) and zsh; the others run
# date(1), and the fraction is zeros
__t_has_clock() {
    case $TEST_SHELL in bash|zsh) return 0 ;; esac
    return 1
}

test_formats_like_date() {
    time.stamp '%Y-%m-%d' v
    assert_eq "$(date +%Y-%m-%d)" "$v"
}

test_prints_without_outvar() {
    run "time.stamp '%Y'"
    assert_eq "$(date +%Y)" "$OUTL"
}

test_fraction_fields() {
    time.stamp '%S.%f|%3f|%1f|%9f' v
    assert_match "$v" '^[0-9]{2}\.[0-9]{6}\|[0-9]{3}\|[0-9]\|[0-9]{9}$'
    # all four come from the same reading
    local f6=${v#*.}; f6=${f6%%|*}
    local f3=${v#*|}; f3=${f3%%|*}
    case $f6 in "$f3"*) ;; *) fail "%3f ($f3) is not the start of %f ($f6)" ;; esac
}

test_percent_escapes() {
    time.stamp '100%% %%f %%3f' v
    assert_eq "100% %f %3f" "$v"
}

test_microseconds_move() {
    time.stamp '%s%f' a
    time.stamp '%s%f' b
    [ "$b" -ge "$a" ] || fail "time went back: $a then $b"
}

test_tz_change_is_seen_within_a_second() {
    local TZ
    export TZ=UTC0
    time.stamp '%H:%M %Z' a
    TZ=JST-9
    time.stamp '%H:%M %Z' b
    unset TZ
    [ "$a" != "$b" ] || fail "same text in UTC and JST: $a"
}

test_format_change_is_seen_within_a_second() {
    time.stamp '%Y' a
    time.stamp '%Y-%m' b
    assert_eq "$a-$(date +%m)" "$b"
}

test_fraction_is_zeros_without_a_clock() {
    __t_has_clock && return 0
    time.stamp '%f|%3f' v
    assert_eq "000000|000" "$v"
}

test_usage() {
    assert_rc 2 'time.stamp'
    assert_rc 2 'time.stamp %Y 1bad'
    assert_rc 2 'time.stamp %Y v extra'
}

test_perf() {
    if __t_has_clock; then
        assert_perf 100 500 'time.stamp "%Y-%m-%dT%H:%M:%S" v' 'no fraction'
        assert_perf 250 500 'time.stamp "%Y-%m-%dT%H:%M:%S.%f" v' 'with %f'
    else
        # one date(1) process per call
        assert_perf 25000 10 'time.stamp "%Y-%m-%dT%H:%M:%S.%f" v' 'date(1)'
    fi
}

