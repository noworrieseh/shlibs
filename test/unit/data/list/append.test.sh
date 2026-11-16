# import: data.list
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_concatenates_two_lists() {
    data.list.list A a b
    data.list.list B c d
    data.list.append A B D
    assert_eq "a|b|c|d|" "$(contents D)"
}

test_concatenates_three_lists() {
    data.list.list A a
    data.list.list B b
    data.list.list C c
    data.list.append A B C D
    assert_eq "a|b|c|" "$(contents D)"
}

test_empty_and_absent_lists_add_nothing() {
    data.list.list A a
    data.list.list E
    data.list.append A E NOPE D
    assert_eq "a|" "$(contents D)"
}

test_replaces_the_destination() {
    data.list.list A a
    data.list.list B b
    data.list.list D x y z
    data.list.append A B D
    assert_eq "a|b|" "$(contents D)"
}

test_the_destination_may_not_be_a_source() {
    data.list.list A a
    data.list.list B b
    assert_rc 2 'data.list.append A B B'
}

test_a_source_may_be_repeated() {
    data.list.list A a b
    data.list.append A A D
    assert_eq "a|b|a|b|" "$(contents D)"
}

test_any_text_is_kept() {
    data.list.list A 'a b' ''
    data.list.list B "x
y"
    data.list.append A B D
    assert_eq "a b||x
y|" "$(contents D)"
}

test_bad_arguments() {
    data.list.list A a
    assert_rc 2 'data.list.append A'
    assert_rc 2 "data.list.append 'bad name' D"
    assert_rc 2 "data.list.append A 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=5000 ;;   # one data.array.get and data.array.push per element
        *)  _budget=2500 ;;
    esac
    assert_perf "$_budget" 200 'data.list.append A B D'
}
