# import: data.map
# import: data.array

test_declared_map() {
    data.map.declare M
    assert_ok 'data.map.ismap M'
    data.map.set M k v
    assert_ok 'data.map.ismap M'
}

test_copy_and_readonly() {
    data.map.declare M; data.map.set M k v
    data.map.copy M C
    assert_ok 'data.map.ismap C'
    data.map.readonly M
    assert_ok 'data.map.ismap M'
}

test_not_maps() {
    assert_rc 1 'data.map.ismap NoSuchMap'
    S=hello; assert_rc 1 'data.map.ismap S'
    E=;      assert_rc 1 'data.map.ismap E'
    data.array.declare A x y
    assert_rc 1 'data.map.ismap A'
    data.map.declare U; data.map.undeclare U
    assert_rc 1 'data.map.ismap U'
}

test_bad_arguments() {
    assert_rc 2 "data.map.ismap 'bad name'"
    assert_rc 2 'data.map.ismap'
    assert_rc 2 'data.map.ismap a b'
}

# every other map function refuses a name that is not a map, instead of reading it or writing it over
test_map_functions_refuse_non_maps() {
    S=hello
    data.array.declare A x
    for _n in S A NoSuchMap; do
        assert_rc 2 "data.map.get $_n k R"
        assert_rc 2 "data.map.set $_n k v"
        assert_rc 2 "data.map.has $_n k"
        assert_rc 2 "data.map.delete $_n k"
        assert_rc 2 "data.map.keys $_n R"
        assert_rc 2 "data.map.values $_n R"
        assert_rc 2 "data.map.equals $_n k v"
        assert_rc 2 "data.map.istrue $_n k"
        assert_rc 2 "data.map.isfalse $_n k"
        assert_rc 2 "data.map.clear $_n"
        assert_rc 2 "data.map.undeclare $_n"
        assert_rc 2 "data.map.readonly $_n"
        assert_rc 2 "data.map.copy $_n D"
    done
    assert_eq hello "$S" "S untouched"
    data.array.get A 0 R; assert_eq x "$R" "A untouched"
    data.array.length A R; assert_eq 1 "$R"
}

# the case that used to go wrong: a local that is not a map.  A bare `local LM` is visible as an
# empty variable in bash and zsh, but dash does not expose it to ${LM+x}, so the default emulation
# cannot see that the name is taken.  Test an assigned empty local in every shell instead.
if [ "$TEST_SHELL" = sh ]; then
    test_local_scalar_is_refused() {
        skip_on sh "dash cannot see a bare local declared without a value" && return 0
    }
else
    test_local_scalar_is_refused() {
        _f() {
            local LM
            data.map.declare LM && return 9
            data.map.set LM a 1 && return 8
            return 0
        }
        assert_ok '_f'
        assert_rc 1 'data.map.ismap LM'
        case $( (set -o posix 2>/dev/null; set) ) in *LM__*) fail "LM__ variables leaked" ;; esac
    }
fi

test_local_empty_scalar_is_refused() {
    _f() {
        local LM=
        data.map.declare LM && return 9
        data.map.set LM a 1 && return 8
        return 0
    }
    assert_ok '_f'
    assert_rc 1 'data.map.ismap LM'
    case $( (set -o posix 2>/dev/null; set) ) in *LM__*) fail "LM__ variables leaked" ;; esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.map.declare M
    case $TEST_SHELL in
        bash3|sh) _budget=100 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 'data.map.ismap M'
}
