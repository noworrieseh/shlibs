# import: data.map

test_removes_every_key() {
    data.map.declare T
    data.map.set T a 1; data.map.set T b 2; data.map.set T c 3
    data.map.clear T
    data.map.keys T K
    set -- $K
    assert_eq 0 "$#"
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

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=500 ;;
        *) _budget=500 ;;
    esac
    data.map.declare T
    # declared once: declaring an existing name fails, so the loop refills it instead
    assert_perf "$_budget" 50 'data.map.set T a 1; data.map.set T b 2; data.map.clear T' '2 sets + clear'
}
