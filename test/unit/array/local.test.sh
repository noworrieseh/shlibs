# import: array

test_an_array_inside_the_function() {
    _f() {
        array.local LA
        array.push LA x 'y z' ''
        array.length LA R1
        array.get LA 1 R2
        array.isarray LA
    }
    assert_ok '_f'
    _f; assert_eq 3 "$R1"; assert_eq 'y z' "$R2"
}

test_scope() {
    _f() { array.local LS; array.push LS v; }
    _f
    case $TEST_SHELL in
        sh)
            # no arrays in POSIX sh: the emulated array is global there (see lib/array/local)
            assert_ok 'array.isarray LS' ;;
        *)
            assert_rc 1 'array.isarray LS' "gone after the function returns" ;;
    esac
}

test_each_call_starts_empty() {
    _f() {
        array.local LC
        array.length LC _n
        [ "$_n" = 0 ] || return 9
        array.push LC old
    }
    assert_ok '_f'
    assert_ok '_f' "a second call starts empty too"
}

test_does_not_touch_a_global_of_the_same_name() {
    skip_on "sh" "array.local is global in sh" && return 0
    array.global GL outer
    _f() { array.local GL; array.push GL inner; }
    _f
    array.join GL , R
    assert_eq outer "$R"
}

test_several_names() {
    _f() {
        array.local LA LB
        array.push LA a; array.push LB b
        array.get LA 0 R1; array.get LB 0 R2
    }
    _f
    assert_eq a "$R1"; assert_eq b "$R2"
}

test_perf() {
    _f() { array.local LP; array.push LP v; }
    case $TEST_SHELL in
        sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 '_f' 'array.local + array.push in a function'
}
