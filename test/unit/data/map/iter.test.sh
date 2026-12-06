# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

test_starts_a_cursor() {
    data.map.global M; data.map.set M a 1
    data.map.iter M CUR; assert_eq 0 $?
    assert_nonempty "${CUR-}" "the cursor variable"
    data.map.iterfree CUR
}

test_empty_map() {
    data.map.global M
    data.map.iter M CUR; assert_eq 0 $?
    assert_rc 1 'data.map.next CUR k v'
}

test_bad_arguments() {
    data.map.global M
    assert_rc 2 'data.map.iter'
    assert_rc 2 'data.map.iter M'
    assert_rc 2 'data.map.iter M CUR extra'
    assert_rc 2 'data.map.iter nomap CUR'
    assert_rc 2 "data.map.iter M 'bad name'"
    assert_rc 2 'data.map.iter M M'                 # a cursor named like its map
    data.map.set M a 1
    assert_eq 1 "$(data.map.get M a)" "the map is untouched"
}

test_ordinary_variable_is_not_a_map() {
    PLAIN=x
    assert_rc 2 'data.map.iter PLAIN CUR'
}

test_iter_again_starts_over() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.iter M CUR
    data.map.next CUR k v
    data.map.iter M CUR                              # start over on the same cursor
    n=0; while data.map.next CUR k v; do n=$((n + 1)); done
    assert_eq 3 "$n"
}

test_leaves_no_keys_array_behind_after_free() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.iter M CUR
    data.map.iterfree CUR
    assert_no_vars CUR
}

# ---- performance ------------------------------------------------------------

# the native versions copy the keys into a list (about 70 us for 50 keys in bash 5.3, 35 in zsh); the
# portable default reads one counter (20 to 45 us).  Budgets for 50 keys.
test_perf() {
    data.map.global P; i=0; while [ "$i" -lt 50 ]; do data.map.set P "k$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash) _budget=500 ;;
        zsh|bash3) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'data.map.iter P CUR' 'iter over 50 keys'
}
