# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_inserts_in_the_middle() {
    data.array.declare a a b c
    data.array.insert_at a 1 X
    assert_eq "a|X|b|c|" "$(contents a)"
}

test_several_values_in_order() {
    data.array.declare a a b
    data.array.insert_at a 1 X Y Z
    assert_eq "a|X|Y|Z|b|" "$(contents a)"
}

test_front_end_and_empty_array() {
    data.array.declare a b
    data.array.insert_at a 0 a
    data.array.insert_at a 2 c
    assert_eq "a|b|c|" "$(contents a)"
    data.array.declare e
    data.array.insert_at e 0 only
    assert_eq "only|" "$(contents e)"
}

test_a_negative_index_counts_from_the_end() {
    data.array.declare a a b c
    data.array.insert_at a -1 X
    assert_eq "a|b|X|c|" "$(contents a)"
    data.array.insert_at a -4 Y
    assert_eq "Y|a|b|X|c|" "$(contents a)"
}

test_out_of_range_changes_nothing() {
    data.array.declare a x y
    assert_rc 1 'data.array.insert_at a 3 z'
    assert_rc 1 'data.array.insert_at a -3 z'
    assert_eq "x|y|" "$(contents a)"
}

test_no_value_changes_nothing() {
    data.array.declare a x
    assert_rc 0 'data.array.insert_at a 0'
    assert_eq "x|" "$(contents a)"
}

test_hostile_values() {
    data.array.declare a x y
    data.array.insert_at a 1 'a b' '' "n
l" '*' '$(touch z)'
    assert_eq 'x|a b||n
l|*|$(touch z)|y|' "$(contents a)"
    assert_no_file z
}

test_insert_then_remove_round_trips() {
    data.array.declare a 0 1 2 3 4
    data.array.insert_at a 2 X
    data.array.remove_at a 2 v
    assert_eq X "$v"
    assert_eq "0|1|2|3|4|" "$(contents a)"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.insert_at 'bad name' 0 v"
    assert_rc 2 "data.array.insert_at a x v"
    assert_rc 2 "data.array.insert_at a '' v"
    assert_rc 2 "data.array.insert_at a 1.5 v"
    assert_eq "x|" "$(contents a)"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p r; data.array.insert_at a 1 q; data.array.join a , v; echo "$v"; }
    assert_out "p,q,r" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Inserting near the front of a 1000-element array: the default moves every later element.
# Measured with the pop that undoes it: bash 5 and 3.2 1.5-1.6 ms (pop copies the array too), zsh 0.2 ms,
# sh 7.9 ms.
test_perf() {
    data.array.declare a; i=0; while [ $i -lt 1000 ]; do data.array.push a $i; i=$((i + 1)); done
    case $TEST_SHELL in
        sh) assert_perf 25000 20 'data.array.insert_at a 1 x; data.array.pop a v' 'insert_at 1 of 1000' ;;
        *)  assert_perf 5000 50 'data.array.insert_at a 1 x; data.array.pop a v' 'insert_at 1 of 1000' ;;
    esac
}
