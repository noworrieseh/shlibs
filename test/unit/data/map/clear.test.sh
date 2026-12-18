# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

test_removes_every_key() {
    data.map.declare T
    data.map.set T a 1; data.map.set T b 2; data.map.set T c 3
    data.map.clear T
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 0 "$n"
    assert_rc 1 'data.map.has T a'
}

test_usable_after_clear() {
    data.map.declare T
    data.map.set T a 1
    data.map.clear T
    data.map.set T a 2
    data.map.get T a r
    assert_eq 2 "$r"
}

test_clear_empty_array() {
    data.map.declare T
    assert_ok 'data.map.clear T'
}

test_other_arrays_untouched() {
    data.map.declare T; data.map.declare U
    data.map.set T a 1; data.map.set U a 2
    data.map.clear T
    data.map.get U a r
    assert_eq 2 "$r"
}

test_keys_with_spaces() {
    data.map.declare T
    data.map.set T 'a b' 1
    data.map.clear T
    assert_rc 1 "data.map.has T 'a b'"
}

test_clears_several_maps() {
    data.map.declare T; data.map.declare U; data.map.declare V
    data.map.set T a 1; data.map.set U b 2
    data.map.clear T U V; assert_eq 0 $?
    assert_rc 1 'data.map.has T a'
    assert_rc 1 'data.map.has U b'
    data.map.set V c 3; data.map.get V c r; assert_eq 3 "$r" "V usable"
}

test_a_name_that_is_not_a_map_clears_nothing() {
    data.map.declare T; data.map.declare U
    data.map.set T a 1; data.map.set U b 2
    assert_rc 2 'data.map.clear T clr_nomap U'
    assert_rc 2 "data.map.clear T 'bad name'"
    data.map.get T a r; assert_eq 1 "$r" "T untouched"
    data.map.get U b r; assert_eq 2 "$r" "U untouched"
}

test_a_readonly_map_clears_nothing() {
    data.map.declare clr_rw; data.map.declare clr_ro
    data.map.set clr_rw a 1; data.map.set clr_ro b 2
    data.map.readonly clr_ro
    assert_rc 1 'data.map.clear clr_rw clr_ro'
    data.map.get clr_rw a r; assert_eq 1 "$r" "writable map untouched"
    data.map.get clr_ro b r; assert_eq 2 "$r" "read-only map untouched"
}

test_no_name_is_rejected() { assert_rc 2 'data.map.clear'; }

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;
        *) _budget=500 ;;
    esac
    data.map.declare T
    # declared once: declaring an existing name fails, so the loop refills it instead
    assert_perf "$_budget" 50 'data.map.set T a 1; data.map.set T b 2; data.map.clear T' '2 sets + clear'
    # one set in each of three maps and one clear of all three
    data.map.declare U; data.map.declare V
    case $TEST_SHELL in
        bash3) _budget=2500 ;;   # emulated maps: about 530 us
        *) _budget=1000 ;;       # about 100-250 us
    esac
    assert_perf "$_budget" 50 'data.map.set T a 1; data.map.set U a 1; data.map.set V a 1; data.map.clear T U V' '3 sets + clear 3'
}
