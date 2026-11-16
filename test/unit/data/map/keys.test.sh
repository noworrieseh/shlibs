# import: data.map

# keys_of ARRAY: sets KN (count) and KL (" k1 k2 ... ")
keys_of() { data.map.keys "$1" __K; set -- $__K; KN=$#; KL=" $* "; }

test_lists_every_key() {
    data.map.declare T
    data.map.set T color blue
    data.map.set T size large
    data.map.set T qty 5
    keys_of T
    assert_eq 3 "$KN"
    assert_contains "$KL" " color "
    assert_contains "$KL" " size "
    assert_contains "$KL" " qty "
}

test_empty_array() {
    data.map.declare T
    keys_of T
    assert_eq 0 "$KN"
}

test_deleted_key_is_gone() {
    data.map.declare T
    data.map.set T a 1; data.map.set T b 2
    data.map.delete T a
    keys_of T
    assert_eq 1 "$KN"
    assert_contains "$KL" " b "
}

test_prints_without_output_variable() {
    data.map.declare T
    data.map.set T only 1
    assert_out only 'data.map.keys T'
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 sh" "ksh_arrays is a zsh option" && return 0
    data.map.declare T
    data.map.set T alpha 1
    data.map.set T beta 2
    setopt localoptions ksh_arrays
    data.map.keys T K
    assert_contains " ${K[*]} " " alpha "
    assert_contains " ${K[*]} " " beta "
    data.map.values T V
    assert_contains " ${V[*]} " " 1 "
    data.map.clear T
    data.map.keys T K2
    assert_eq 0 "${#K2[@]}" "keys after clear"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    data.map.declare T; i=0; while [ "$i" -lt 50 ]; do data.map.set T "k$i" "v$i"; i=$((i + 1)); done
    case $TEST_SHELL in
        bash3|sh) _budget=5000 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'data.map.keys T K' 'keys of 50'
}
