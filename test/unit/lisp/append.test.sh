# import: lisp
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_concatenates_two_lists() {
    lisp.list A a b
    lisp.list B c d
    lisp.append A B D
    assert_eq "a|b|c|d|" "$(contents D)"
}

test_concatenates_three_lists() {
    lisp.list A a
    lisp.list B b
    lisp.list C c
    lisp.append A B C D
    assert_eq "a|b|c|" "$(contents D)"
}

test_empty_and_absent_lists_add_nothing() {
    lisp.list A a
    lisp.list E
    lisp.append A E NOPE D
    assert_eq "a|" "$(contents D)"
}

test_replaces_the_destination() {
    lisp.list A a
    lisp.list B b
    lisp.list D x y z
    lisp.append A B D
    assert_eq "a|b|" "$(contents D)"
}

test_the_destination_may_not_be_a_source() {
    lisp.list A a
    lisp.list B b
    assert_rc 2 'lisp.append A B B'
}

test_a_source_may_be_repeated() {
    lisp.list A a b
    lisp.append A A D
    assert_eq "a|b|a|b|" "$(contents D)"
}

test_any_text_is_kept() {
    lisp.list A 'a b' ''
    lisp.list B "x
y"
    lisp.append A B D
    assert_eq "a b||x
y|" "$(contents D)"
}

test_bad_arguments() {
    lisp.list A a
    assert_rc 2 'lisp.append A'
    assert_rc 2 "lisp.append 'bad name' D"
    assert_rc 2 "lisp.append A 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=5000 ;;   # one array.get and array.push per element
        *)  _budget=2500 ;;
    esac
    assert_perf "$_budget" 200 'lisp.append A B D'
}
