# import: map

test_removes_every_key() {
    map.declare T
    map.set T a 1; map.set T b 2; map.set T c 3
    map.clear T
    map.keys T K
    set -- $K
    assert_eq 0 "$#"
    assert_rc 1 'map.has T a'
}

test_usable_after_clear() {
    map.declare T
    map.set T a 1
    map.clear T
    map.set T a 2
    map.get T a r
    assert_eq 2 "$r"
}

test_clear_empty_array() {
    map.declare T
    assert_ok 'map.clear T'
}

test_other_arrays_untouched() {
    map.declare T; map.declare U
    map.set T a 1; map.set U a 2
    map.clear T
    map.get U a r
    assert_eq 2 "$r"
}

test_keys_with_spaces() {
    map.declare T
    map.set T 'a b' 1
    map.clear T
    assert_rc 1 "map.has T 'a b'"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 ;;
        *) _budget=500 ;;
    esac
    map.declare T
    # declared once: declaring an existing name fails, so the loop refills it instead
    assert_perf "$_budget" 50 'map.set T a 1; map.set T b 2; map.clear T' '2 sets + clear'
}
