# import: map

# keys_of ARRAY: sets KN (count) and KL (" k1 k2 ... ")
keys_of() { map.keys "$1" __K; set -- $__K; KN=$#; KL=" $* "; }

test_lists_every_key() {
    map.declare T
    map.set T color blue
    map.set T size large
    map.set T qty 5
    keys_of T
    assert_eq 3 "$KN"
    assert_contains "$KL" " color "
    assert_contains "$KL" " size "
    assert_contains "$KL" " qty "
}

test_empty_array() {
    map.declare T
    keys_of T
    assert_eq 0 "$KN"
}

test_deleted_key_is_gone() {
    map.declare T
    map.set T a 1; map.set T b 2
    map.delete T a
    keys_of T
    assert_eq 1 "$KN"
    assert_contains "$KL" " b "
}

test_prints_without_output_variable() {
    map.declare T
    map.set T only 1
    assert_out only 'map.keys T'
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 sh" "ksh_arrays is a zsh option" && return 0
    map.declare T
    map.set T alpha 1
    map.set T beta 2
    setopt localoptions ksh_arrays
    map.keys T K
    assert_contains " ${K[*]} " " alpha "
    assert_contains " ${K[*]} " " beta "
    map.values T V
    assert_contains " ${V[*]} " " 1 "
    map.clear T
    map.keys T K2
    assert_eq 0 "${#K2[@]}" "keys after clear"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/map/DESIGN.md).
test_perf() {
    map.declare T; i=0; while [ "$i" -lt 50 ]; do map.set T "k$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash3|sh) _budget=5000 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'map.keys T K' 'keys of 50'
}
