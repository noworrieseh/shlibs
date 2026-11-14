# import: map

setup() { map.declare T; map.set T color blue; map.set T qty 5; }

test_into_variable() {
    map.get T color r
    assert_eq blue "$r"
}

test_prints_without_output_variable() {
    assert_out blue 'map.get T color'
}

test_missing_key_clears_the_variable() {
    r=STALE
    map.get T nosuch r
    assert_eq "" "$r"
}

test_missing_key_prints_nothing() {
    assert_out "" 'map.get T nosuch'
}

test_output_variable_can_be_a_local() {
    _f() { local v; map.get T color v; echo "$v"; }
    assert_out blue '_f'
    assert_empty "${v-}" "global v must not be set"
}

test_output_variable_may_use_internal_names() {
    map.get T color _arr
    assert_eq blue "$_arr" "variable named _arr"
    map.get T qty _dest
    assert_eq 5 "$_dest" "variable named _dest"
}

test_array_may_use_internal_names() {
    map.declare _arr
    map.set _arr x 1
    map.get _arr x r
    assert_eq 1 "$r"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'map.get T color r'
}
