# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

test_drops_the_cursor() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.iter M FRE
    data.map.next FRE k v
    data.map.iterfree FRE; assert_eq 0 $?
    assert_no_vars FRE
    assert_rc 2 'data.map.next FRE k v'
}

test_map_is_untouched() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.iter M FRE
    data.map.iterfree FRE
    assert_eq 1 "$(data.map.get M a)"
    assert_eq 2 "$(data.map.get M b)"
}

test_harmless_when_there_is_no_cursor() {
    data.map.iterfree NEVERMADE; assert_eq 0 $?
}

test_cursor_can_be_made_again() {
    data.map.global M; data.map.set M a 1
    data.map.iter M FRE
    data.map.iterfree FRE
    data.map.iter M FRE; assert_eq 0 $?
    data.map.next FRE k v
    assert_eq a "$k"
    data.map.iterfree FRE
}

test_bad_arguments() {
    assert_rc 2 'data.map.iterfree'
    assert_rc 2 "data.map.iterfree 'bad name'"
    assert_rc 2 'data.map.iterfree A B'
}

# ---- performance ------------------------------------------------------------

# the cursor has to be made again for every call, so this times iter and iterfree together
test_perf() {
    data.map.global P; i=0; while [ "$i" -lt 50 ]; do data.map.set P "k$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash) _budget=1000 ;;          # data.array.isarray and undeclare, then iter: 130 us
        zsh|bash3) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 50 'data.map.iter P FRE; data.map.iterfree FRE' 'iter and iterfree, 50 keys'
}
