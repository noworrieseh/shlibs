# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.sequence
. "$TEST_ROOT/test/unit/data/sequence/_helpers.sh"

test_drops_the_cursor() {
    data.sequence.new S 1 3
    data.sequence.iter S FRE
    data.sequence.next FRE n
    data.sequence.iterfree FRE; assert_eq 0 $?
    assert_no_vars FRE
    assert_rc 2 'data.sequence.next FRE n'
}

test_the_sequence_is_untouched() {
    data.sequence.new S 1 3
    data.sequence.iter S FRE
    data.sequence.iterfree FRE
    walk S
    assert_eq '1 2 3 ' "$W"
}

test_a_cursor_freed_before_its_first_number() {
    data.sequence.new S 1 3
    data.sequence.iter S FRE
    data.sequence.iterfree FRE
    assert_no_vars FRE
}

test_harmless_when_there_is_no_cursor() {
    data.sequence.iterfree NEVERMADE; assert_eq 0 $?
    data.sequence.new S 1 1
    data.sequence.iter S FRE
    while data.sequence.next FRE n; do :; done      # run out: already gone
    data.sequence.iterfree FRE; assert_eq 0 $?
}

test_cursor_can_be_made_again() {
    data.sequence.new S 4 6
    data.sequence.iter S FRE
    data.sequence.iterfree FRE
    data.sequence.iter S FRE; assert_eq 0 $?
    data.sequence.next FRE n
    assert_eq 4 "$n"
    data.sequence.iterfree FRE
}

test_other_cursors_are_untouched() {
    data.sequence.new S 1 3
    data.sequence.iter S A
    data.sequence.iter S B
    data.sequence.iterfree A
    data.sequence.next B n
    assert_eq 1 "$n"
    data.sequence.iterfree B
}

test_bad_arguments() {
    assert_rc 2 'data.sequence.iterfree'
    assert_rc 2 "data.sequence.iterfree 'bad name'"
    assert_rc 2 "data.sequence.iterfree 'A;touch pwned'"
    assert_rc 2 'data.sequence.iterfree A B'
    if [ -e pwned ]; then fail "a name was executed"; fi
}

# ---- performance ------------------------------------------------------------

# the cursor has to be made again for every call, so this times iter and iterfree together
test_perf() {
    data.sequence.new P 1 100
    assert_perf 1000 500 'data.sequence.iter P FRE; data.sequence.iterfree FRE' 'iter and iterfree'
}
