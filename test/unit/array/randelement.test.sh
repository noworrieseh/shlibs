# import: array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_returns_an_element_of_the_array() {
    array.declare a red green blue
    array.randelement a v
    case " red green blue " in *" $v "*) ;; *) fail "got [$v], which is not an element" ;; esac
}

test_prints_without_an_output_variable() {
    array.declare a only
    assert_out only 'array.randelement a'
}

test_every_element_is_eventually_chosen() {
    array.declare a a b c
    seen=
    i=0
    while [ $i -lt 300 ]; do
        array.randelement a v
        case "$seen" in *"$v"*) ;; *) seen="$seen$v" ;; esac
        i=$((i + 1))
    done
    assert_eq 3 "${#seen}" "elements seen: $seen"
}

test_empty_array_fails_and_clears_the_variable() {
    array.declare a
    v=STALE
    array.randelement a v
    assert_eq 1 "$?"
    assert_eq "" "$v"
}

test_the_array_is_not_changed() {
    array.declare a x y z
    array.randelement a v
    assert_eq "x|y|z|" "$(contents a)"
}

test_bad_names_are_rejected() {
    assert_rc 2 "array.randelement 'bad name'"
    array.declare a x
    assert_rc 2 "array.randelement a 'bad name'"
}

test_works_under_shlibs_compat() {
    f() { array.declare a only; array.randelement a v; echo "$v"; }
    assert_out only 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a red green blue
    case $TEST_SHELL in
        sh) _budget=500 _n=500 ;;   # portable default: two rand.rand draws, no process (about 70 us)
        *) _budget=250 _n=500 ;;
    esac
    assert_perf "$_budget" "$_n" 'array.randelement a v'
}
