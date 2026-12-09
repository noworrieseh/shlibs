# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc._helpers

test_ms_from_decimal_seconds() {
    __proc_ms 2 a; __proc_ms 0.25 b; __proc_ms 1.5 c; __proc_ms 0.0105 d; __proc_ms 010 e; __proc_ms 0.008 f; __proc_ms 3. g
    assert_eq '2000 250 1500 10 10000 8 3000' "$a $b $c $d $e $f $g"
}

test_ms_refuses_what_is_not_a_decimal() {
    __proc_ms '' v; _a=$?
    __proc_ms . v; _b=$?
    __proc_ms 1.2.3 v; _c=$?
    __proc_ms -1 v; _d=$?
    __proc_ms 1s v; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

test_secs_is_an_operand_sleep_takes() {
    __proc_secs 2500 a; __proc_secs 10 b; __proc_secs 3000 c
    if [ "$__proc_fracsleep" = 1 ]; then
        assert_eq '2.500 0.010 3.000' "$a $b $c"
    else
        assert_eq '3 1 3' "$a $b $c"
    fi
}

test_secs_rounds_up_where_sleep_takes_whole_seconds() {
    __proc_fracsleep=0
    __proc_secs 2500 a; __proc_secs 10 b; __proc_secs 3000 c
    unset __proc_fracsleep
    assert_eq '3 1 3' "$a $b $c"
}

test_ended_for_a_process_that_is_gone_and_not_for_a_running_one() {
    sleep 30 &
    _s=$!
    t_track "$_s"
    __proc_ended "$_s"; _a=$?
    kill "$_s"; wait "$_s" 2>/dev/null
    __proc_ended "$_s"; _b=$?
    assert_eq 10 "$_a$_b"
}

test_perf() {
    assert_perf 250 500 '__proc_ms 1.25 v'
}
