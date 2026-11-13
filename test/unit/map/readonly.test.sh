# import: map

setup() { map.declare R; map.set R k v; map.set R 'a b' 2; map.readonly R; }

test_reads_still_work() {
    map.get R k r;     assert_eq v "$r"
    assert_ok 'map.has R k'
    map.keys R K;      assert_contains "$K" k
    map.values R V;    assert_contains "$V" v
}

test_set_existing_key_fails() {
    assert_rc 1 'map.set R k z'
    map.get R k r
    assert_eq v "$r" "value unchanged"
}

test_set_new_key_fails() {
    assert_rc 1 'map.set R new z'
    assert_rc 1 'map.has R new'
}

test_delete_fails() {
    assert_rc 1 'map.delete R k'
    assert_ok 'map.has R k'
}

test_clear_fails() {
    assert_rc 1 'map.clear R'
    assert_ok "map.has R 'a b'"
}

test_undeclare_fails() {
    assert_rc 1 'map.undeclare R'
    map.get R k r
    assert_eq v "$r"
}

# A failed write returns; it must not abort the caller (the shell's own readonly error does that in
# bash 5) nor exit the shell (it does that in POSIX sh).
test_caller_carries_on() {
    f() { map.set R k z; echo "after $?"; }
    run 'f; echo next'
    assert_eq "after 1
next" "$OUTL"
}

test_twice_is_fine() {
    assert_ok 'map.readonly R'
}

test_other_maps_stay_writable() {
    map.declare W
    assert_ok 'map.set W k z'
    map.get W k r
    assert_eq z "$r"
}

test_not_a_map_is_status_1() {
    assert_rc 1 'map.readonly NOPE'
    S='-A x'
    assert_rc 1 'map.readonly S'
}

test_bad_name_is_status_2() {
    assert_rc 2 'map.readonly 1bad'
    assert_rc 2 'map.readonly ""'
}

test_empty_map() {
    map.declare E
    assert_ok 'map.readonly E'
    assert_rc 1 'map.set E k v'
}

# ---- performance ------------------------------------------------------------

# A fresh map each call: readonly cannot be undone.
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 ;;   # emulated: readonly on each item variable
        *)        _budget=2000 ;;  # native: one typeset -p in a command substitution (a fork)
    esac
    _i=0
    assert_perf "$_budget" 20 'map.declare "P$_i"; map.set "P$_i" a 1; map.readonly "P$_i"; _i=$((_i + 1))' 'declare + set + readonly'
}
