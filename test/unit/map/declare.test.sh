# import: map

test_declared_array_starts_empty() {
    map.declare T
    map.keys T K
    set -- $K
    assert_eq 0 "$#" "key count"
}

test_instance_aliases_are_created() {
    map.declare T
    run 'T.set color blue'
    assert_eq 0 "$RC" "T.set rc"
    run 'T.get color r'
    assert_eq blue "$r" "T.get"
    run 'T.has color'
    assert_eq 0 "$RC" "T.has rc"
}

test_two_arrays_are_independent() {
    map.declare A1
    map.declare A2
    map.set A1 k one
    map.set A2 k two
    map.get A1 k v1
    map.get A2 k v2
    assert_eq one "$v1"
    assert_eq two "$v2"
}

test_array_names_sharing_a_prefix_do_not_collide() {
    map.declare A
    map.declare A_B
    map.set A B_x one
    map.set A_B x two
    map.get A B_x v1
    map.get A_B x v2
    assert_eq one "$v1" "array A"
    assert_eq two "$v2" "array A_B"
}

test_existing_map_is_status_1() {
    map.declare T
    map.set T k v
    assert_rc 1 'map.declare T'
    map.get T k r
    assert_eq v "$r" "the map is untouched"
}

test_existing_variable_is_status_1() {
    T=scalar
    assert_rc 1 'map.declare T'
    assert_eq scalar "$T" "the variable is untouched"
}

test_undeclare_frees_the_name() {
    map.declare T
    map.undeclare T
    assert_ok 'map.declare T'
}

test_bad_name_is_status_2() {
    assert_rc 2 'map.declare 1bad'
    assert_rc 2 'map.declare "a-b"'
    assert_rc 2 'map.declare ""'
}

# Maps named like the locals map.* once had (declare: name, item; undeclare: item; readonly: decl,
# word): an unprefixed local would hide the caller's map.
test_names_of_old_locals() {
    for _m in name item decl word; do
        assert_ok "map.declare $_m" "declare $_m"
        map.set "$_m" k "v$_m"
        map.get "$_m" k _r
        assert_eq "v$_m" "$_r" "get $_m"
        assert_ok "map.undeclare $_m" "undeclare $_m"
        assert_rc 1 "map.ismap $_m" "$_m is gone"
    done
    map.declare decl; map.set decl k v
    assert_ok 'map.readonly decl'
    assert_rc 1 'map.set decl k z'
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    # a fresh name each call: declaring a name twice now fails
    _i=0
    assert_perf "$_budget" 200 'map.declare "T$_i"; _i=$((_i + 1))' 'map.declare'
}
