# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map

test_starts_a_cursor() {
    data.array.global A x y
    data.array.iter A CUR; assert_eq 0 $?
    assert_nonempty "${CUR-}" "the cursor variable"
    data.array.iterfree CUR
}

test_empty_array() {
    data.array.global A
    data.array.iter A CUR; assert_eq 0 $?
    assert_rc 1 'data.array.next CUR i v'
}

test_bad_arguments() {
    data.array.global A x
    assert_rc 2 'data.array.iter'
    assert_rc 2 'data.array.iter A'
    assert_rc 2 'data.array.iter A CUR extra'
    assert_rc 2 'data.array.iter noarray CUR'
    assert_rc 2 "data.array.iter A 'bad name'"
    assert_rc 2 "data.array.iter 'bad name' CUR"
    assert_rc 2 'data.array.iter A A'                 # a cursor named like its array
    data.array.get A 0 v
    assert_eq x "$v" "the array is untouched"
}

test_not_an_array_is_status_2() {
    PLAIN=x
    data.map.global M; data.map.set M 0 zero
    assert_rc 2 'data.array.iter PLAIN CUR' "scalar"
    assert_rc 2 'data.array.iter M CUR' "map"
    assert_eq x "$PLAIN" "scalar unchanged"
}

test_iter_again_starts_over() {
    data.array.global A a b c
    data.array.iter A CUR
    data.array.next CUR i v
    data.array.iter A CUR                             # start over on the same cursor
    n=0; while data.array.next CUR i v; do n=$((n + 1)); done
    assert_eq 3 "$n"
}

test_leaves_nothing_after_free() {
    data.array.global A a b
    data.array.iter A CUR
    data.array.iterfree CUR
    assert_no_vars CUR
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global P; i=0; while [ "$i" -lt 50 ]; do data.array.append P "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in             # one isarray call: 15 us in sh, 35 to 60 in the others
        dash) _budget=100 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 50 'data.array.iter P CUR' 'iter'
}
