# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.sequence
# import: data.array
# import: data.map
. "$TEST_ROOT/test/unit/data/sequence/_helpers.sh"

test_starts_a_cursor_that_walks_the_sequence() {
    data.sequence.new S 1 10 3
    data.sequence.iter S CUR; rc=$?
    assert_eq 0 "$rc"
    out=
    while data.sequence.next CUR n; do out="$out$n "; done
    assert_eq '1 4 7 10 ' "$out"
}

test_the_sequence_is_untouched() {
    data.sequence.new S 1 3
    before=$S
    data.sequence.iter S CUR
    data.sequence.next CUR n
    assert_eq "$before" "$S"
    walk S
    assert_eq '1 2 3 ' "$W"
}

test_the_cursor_is_a_copy() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    data.sequence.new S 10 20                 # changing or unsetting S ...
    unset S                                   # ... does not change a walk already started
    out=
    while data.sequence.next CUR n; do out="$out$n "; done
    assert_eq '1 2 3 ' "$out"
}

test_iter_again_starts_over() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    data.sequence.next CUR n
    data.sequence.next CUR n
    data.sequence.iter S CUR; rc=$?
    assert_eq 0 "$rc"
    out=
    while data.sequence.next CUR n; do out="$out$n "; done
    assert_eq '1 2 3 ' "$out"
}

test_two_cursors_over_one_sequence_are_independent() {
    data.sequence.new S 1 3
    data.sequence.iter S A
    data.sequence.iter S B
    data.sequence.next A a1; data.sequence.next A a2
    data.sequence.next B b1
    assert_eq '1 2' "$a1 $a2"
    assert_eq 1 "$b1"
    data.sequence.next A a3
    data.sequence.next B b2
    assert_eq 3 "$a3"
    assert_eq 2 "$b2"
}

test_nested_loops_each_have_a_cursor() {
    data.sequence.new X 1 3
    data.sequence.new Y 1 2
    out=
    data.sequence.iter X OUTER
    while data.sequence.next OUTER x; do
        data.sequence.iter Y INNER
        while data.sequence.next INNER y; do out="$out$x$y "; done
    done
    assert_eq '11 12 21 22 31 32 ' "$out"
}

test_a_cursor_over_an_empty_sequence_ends_at_once() {
    data.sequence.new S 3 1
    data.sequence.iter S CUR; rc=$?
    assert_eq 0 "$rc"
    assert_rc 1 'data.sequence.next CUR n'
}

test_a_sequence_with_a_billion_numbers_is_just_text() {
    data.sequence.new S 1 1000000000
    data.sequence.iter S CUR
    assert_ok 'test ${#CUR} -lt 50'
    n=0
    while data.sequence.next CUR v; do n=$((n + 1)); [ "$n" -lt 3 ] || break; done
    data.sequence.iterfree CUR
    assert_eq 3 "$v"
}

test_prints_nothing() {
    data.sequence.new S 1 3
    run 'data.sequence.iter S CUR'
    assert_eq 0 "$RC"
    assert_empty "$OUT"
}

test_a_name_that_is_not_a_sequence_is_status_2() {
    data.sequence.iter NOSUCH CUR; assert_eq 2 $? "unset"
    PLAIN=hello;   data.sequence.iter PLAIN CUR; assert_eq 2 $? "text"
    P1='1 2';      data.sequence.iter P1 CUR; assert_eq 2 $? "two numbers"
    P2='1 2 3 4';  data.sequence.iter P2 CUR; assert_eq 2 $? "four numbers"
    P3='1 2 0';    data.sequence.iter P3 CUR; assert_eq 2 $? "a step of 0"
    P4='01 2 1';   data.sequence.iter P4 CUR; assert_eq 2 $? "a leading zero"
    P5='+1 2 1';   data.sequence.iter P5 CUR; assert_eq 2 $? "a plus sign"
    P6='1 2 x';    data.sequence.iter P6 CUR; assert_eq 2 $? "not a number"
    P7='1  2 1';   data.sequence.iter P7 CUR; assert_eq 2 $? "a double space"
    P8='1 2 1 ';   data.sequence.iter P8 CUR; assert_eq 2 $? "a trailing space"
    P9='1234567890123456789 2 1'; data.sequence.iter P9 CUR; assert_eq 2 $? "19 digits"
    data.array.global ARR a b c
    data.sequence.iter ARR CUR; assert_eq 2 $? "an array"
    data.map.global MAP
    data.sequence.iter MAP CUR; assert_eq 2 $? "a map"
    assert_no_vars CUR
}

test_a_failed_iter_leaves_the_cursor_alone() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    data.sequence.next CUR n
    data.sequence.iter NOSUCH CUR
    data.sequence.next CUR n
    assert_eq 2 "$n" "still the old cursor"
}

test_a_cursor_cannot_be_named_like_its_sequence() {
    data.sequence.new S 1 3
    assert_rc 2 'data.sequence.iter S S'
    walk S
    assert_eq '1 2 3 ' "$W" "S is intact"
}

test_bad_arguments() {
    data.sequence.new S 1 3
    assert_rc 2 'data.sequence.iter'
    assert_rc 2 'data.sequence.iter S'
    assert_rc 2 'data.sequence.iter S CUR X'
    assert_rc 2 "data.sequence.iter 'bad name' CUR"
    assert_rc 2 "data.sequence.iter S 'bad name'"
    assert_rc 2 "data.sequence.iter S 'C;ls'"
    assert_rc 2 "data.sequence.iter S ''"
}

test_leaves_no_variables_behind() {
    data.sequence.new S 1 3
    data.sequence.iter S CUR
    data.sequence.iterfree CUR
    assert_no_vars __dsi_
    assert_no_vars __dss_
    assert_no_vars CUR
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.sequence.new P 1 100 3
    # 53 us in dash, 89 to 114 in the others (measured): reading SEQ back checks its three numbers with
    # data.sequence._int, so it costs more than next
    assert_perf 500 500 'data.sequence.iter P CUR' 'iter'
}
