# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array

test_drops_the_cursor() {
    data.array.global A a b
    data.array.iter A FRE
    data.array.next FRE i v
    data.array.iterfree FRE; assert_eq 0 $?
    assert_no_vars FRE
    assert_rc 2 'data.array.next FRE i v'
}

test_array_is_untouched() {
    data.array.global A a b
    data.array.iter A FRE
    data.array.iterfree FRE
    data.array.length A n
    assert_eq 2 "$n"
    data.array.get A 1 v; assert_eq b "$v"
}

test_harmless_when_there_is_no_cursor() {
    data.array.iterfree NEVERMADE; assert_eq 0 $?
}

test_cursor_can_be_made_again() {
    data.array.global A a
    data.array.iter A FRE
    data.array.iterfree FRE
    data.array.iter A FRE; assert_eq 0 $?
    data.array.next FRE i v
    assert_eq a "$v"
    data.array.iterfree FRE
}

test_bad_arguments() {
    assert_rc 2 'data.array.iterfree'
    assert_rc 2 "data.array.iterfree 'bad name'"
    assert_rc 2 'data.array.iterfree A B'
}

# ---- performance ------------------------------------------------------------

# the cursor has to be made again for every call, so this times iter and iterfree together
test_perf() {
    data.array.global P; i=0; while [ "$i" -lt 10 ]; do data.array.append P "v$i"; i=$((i + 1)); done
    assert_perf 250 50 'data.array.iter P FRE; data.array.iterfree FRE' 'iter and iterfree'
}
