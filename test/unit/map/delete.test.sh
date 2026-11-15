# import: map

setup() { map.declare T; map.set T a 1; map.set T b 2; map.set T c 3; }

test_removes_only_that_key() {
    map.delete T b
    assert_rc 1 'map.has T b'
    assert_ok 'map.has T a'
    assert_ok 'map.has T c'
    map.get T c r
    assert_eq 3 "$r"
}

test_missing_key_is_harmless() {
    run 'map.delete T nosuch'
    assert_ok 'map.has T a'
}

test_can_set_again_after_delete() {
    map.delete T a
    map.set T a 9
    map.get T a r
    assert_eq 9 "$r"
}

test_delete_everything() {
    map.delete T a; map.delete T b; map.delete T c
    map.keys T K
    set -- $K
    assert_eq 0 "$#"
    map.set T z 1
    map.get T z r
    assert_eq 1 "$r"
}

test_key_with_space() {
    map.set T 'x y' 1
    map.delete T 'x y'
    assert_rc 1 "map.has T 'x y'"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'map.set T k v; map.delete T k' 'set + delete'
}
