# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_returns_an_element_of_the_array() {
    data.array.declare a red green blue
    data.array.randelement a v
    case " red green blue " in *" $v "*) ;; *) fail "got [$v], which is not an element" ;; esac
}

test_prints_without_an_output_variable() {
    data.array.declare a only
    assert_out only 'data.array.randelement a'
}

test_every_element_is_eventually_chosen() {
    data.array.declare a a b c
    seen=
    i=0
    while [ $i -lt 300 ]; do
        data.array.randelement a v
        case "$seen" in *"$v"*) ;; *) seen="$seen$v" ;; esac
        i=$((i + 1))
    done
    assert_eq 3 "${#seen}" "elements seen: $seen"
}

test_empty_array_fails_and_clears_the_variable() {
    data.array.declare a
    v=STALE
    data.array.randelement a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_the_array_is_not_changed() {
    data.array.declare a x y z
    data.array.randelement a v
    assert_eq "x|y|z|" "$(contents a)"
}

test_bad_names_are_rejected() {
    assert_rc 2 "data.array.randelement 'bad name'"
    data.array.declare a x
    assert_rc 2 "data.array.randelement a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a only; data.array.randelement a v; echo "$v"; }
    assert_out only 'shlibs.compat f'
}

# a name that is not an array (a scalar, a map, nothing) is refused with status 2 and left alone, as in
# every shell; data.map.* refuses a non-map the same way
test_not_an_array_is_status_2() {
    data.array.isarray naa_src || data.array.global naa_src 1
    naa_s=keep; data.map.ismap naa_m || data.map.global naa_m; data.map.set naa_m 0 zero
    assert_rc 2 'data.array.randelement naa_s v' "scalar"
    assert_eq keep "$naa_s" "scalar unchanged"
    assert_rc 2 'data.array.randelement naa_m v' "map"
    data.map.get naa_m 0 naa_v; assert_eq zero "$naa_v" "map unchanged"
    assert_rc 2 'data.array.randelement naa_unset v' "unset"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.randelement' "too few"
    assert_rc 2 'data.array.randelement ac_A v x' "too many"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a red green blue
    case $TEST_SHELL in
        sh) _budget=500 _n=500 ;;   # portable default: two rand.rand draws, no process (about 70 us)
        *) _budget=250 _n=500 ;;
    esac
    assert_perf "$_budget" "$_n" 'data.array.randelement a v'
}
