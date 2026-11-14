# import: map
# import: array

test_declared_map() {
    map.declare M
    assert_ok 'map.ismap M'
    map.set M k v
    assert_ok 'map.ismap M'
}

test_copy_and_readonly() {
    map.declare M; map.set M k v
    map.copy M C
    assert_ok 'map.ismap C'
    map.readonly M
    assert_ok 'map.ismap M'
}

test_not_maps() {
    assert_rc 1 'map.ismap NoSuchMap'
    S=hello; assert_rc 1 'map.ismap S'
    E=;      assert_rc 1 'map.ismap E'
    array.declare A x y
    assert_rc 1 'map.ismap A'
    map.declare U; map.undeclare U
    assert_rc 1 'map.ismap U'
}

test_bad_arguments() {
    assert_rc 2 "map.ismap 'bad name'"
    assert_rc 2 'map.ismap'
    assert_rc 2 'map.ismap a b'
}

# every other map function refuses a name that is not a map, instead of reading it or writing it over
test_map_functions_refuse_non_maps() {
    S=hello
    array.declare A x
    for _n in S A NoSuchMap; do
        assert_rc 2 "map.get $_n k R"
        assert_rc 2 "map.set $_n k v"
        assert_rc 2 "map.has $_n k"
        assert_rc 2 "map.delete $_n k"
        assert_rc 2 "map.keys $_n R"
        assert_rc 2 "map.values $_n R"
        assert_rc 2 "map.equals $_n k v"
        assert_rc 2 "map.istrue $_n k"
        assert_rc 2 "map.isfalse $_n k"
        assert_rc 2 "map.clear $_n"
        assert_rc 2 "map.undeclare $_n"
        assert_rc 2 "map.readonly $_n"
        assert_rc 2 "map.copy $_n D"
    done
    assert_eq hello "$S" "S untouched"
    array.get A 0 R; assert_eq x "$R" "A untouched"
    array.length A R; assert_eq 1 "$R"
}

# the case that used to go wrong: a local that is not a map
test_local_scalar_is_refused() {
    _f() {
        local LM
        map.declare LM && return 9
        map.set LM a 1 && return 8
        return 0
    }
    assert_ok '_f'
    assert_rc 1 'map.ismap LM'
    case $( (set -o posix 2>/dev/null; set) ) in *LM__*) fail "LM__ variables leaked" ;; esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    map.declare M
    case $TEST_SHELL in
        bash3|sh) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'map.ismap M'
}
