# import: data.array
# import: shlibs.compat
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_from_the_middle() {
    data.array.declare a a b c d
    data.array.remove_at a 1 v
    assert_eq b "$v"
    assert_eq "a|c|d|" "$(contents a)"
}

test_first_and_last() {
    data.array.declare a a b c
    data.array.remove_at a 0 v; assert_eq a "$v"
    data.array.remove_at a 1 v; assert_eq c "$v"
    assert_eq "b|" "$(contents a)"
    data.array.remove_at a 0 v; assert_eq b "$v"
    data.array.length a n; assert_eq 0 "$n"
}

test_a_negative_index_counts_from_the_end() {
    data.array.declare a a b c d
    data.array.remove_at a -1 v; assert_eq d "$v"
    data.array.remove_at a -3 v; assert_eq a "$v"
    assert_eq "b|c|" "$(contents a)"
}

test_prints_without_an_output_variable() {
    data.array.declare a x y
    assert_out y 'data.array.remove_at a 1'
}

test_out_of_range_changes_nothing() {
    data.array.declare a x y
    v=STALE
    assert_rc 1 'data.array.remove_at a 2 v'
    assert_eq "" "$v"
    assert_rc 1 'data.array.remove_at a -3'
    data.array.declare e
    assert_rc 1 'data.array.remove_at e 0'
    assert_eq "x|y|" "$(contents a)"
}

test_elements_with_spaces_newlines_and_empty_strings() {
    data.array.declare a 'a b' '' "x
y" '*' '$(echo hi)'
    data.array.remove_at a 1 v
    assert_eq "" "$v"
    data.array.remove_at a 1 v
    assert_eq "x
y" "$v"
    assert_eq 'a b|*|$(echo hi)|' "$(contents a)"
}

test_bad_arguments_are_rejected() {
    data.array.declare a x
    assert_rc 2 "data.array.remove_at 'bad name' 0"
    assert_rc 2 "data.array.remove_at a x"
    assert_rc 2 "data.array.remove_at a ''"
    assert_rc 2 "data.array.remove_at a 1.5"
    assert_rc 2 "data.array.remove_at a 0 'bad name'"
    assert_eq "x|" "$(contents a)"
}

test_works_under_shlibs_compat() {
    f() { data.array.declare a p q r; data.array.remove_at a 1 v; data.array.length a n; echo "$v $n"; }
    assert_out "q 2" 'shlibs.compat f'
}

# ---- performance ------------------------------------------------------------

# Removing near the front of a 1000-element array: the default moves every later element.
test_perf() {
    data.array.declare a; i=0; while [ $i -lt 1000 ]; do data.array.push a $i; i=$((i + 1)); done
    # bash 5 and bash 3.2 0.7 ms, zsh 0.14 ms: two slices; sh 6.8 ms: the default copies the 998 later
    # elements one variable at a time
    case $TEST_SHELL in
        sh) assert_perf 25000 20 'data.array.remove_at a 1 v; data.array.push a x' 'remove_at 1 of 1000' ;;
        *)  assert_perf 5000 50 'data.array.remove_at a 1 v; data.array.push a x' 'remove_at 1 of 1000' ;;
    esac
}
