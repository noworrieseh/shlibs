# import: data.array

test_an_array_inside_the_function() {
    _f() {
        data.array.local LA
        data.array.push LA x 'y z' ''
        data.array.length LA R1
        data.array.get LA 1 R2
        data.array.isarray LA
    }
    assert_ok '_f'
    _f; assert_eq 3 "$R1"; assert_eq 'y z' "$R2"
}

test_scope() {
    _f() { data.array.local LS; data.array.push LS v; }
    _f
    case $TEST_SHELL in
        sh)
            # no arrays in POSIX sh: the emulated array is global there (see lib/data/array/local)
            assert_ok 'data.array.isarray LS' ;;
        *)
            assert_rc 1 'data.array.isarray LS' "gone after the function returns" ;;
    esac
}

test_each_call_starts_empty() {
    _f() {
        data.array.local LC
        data.array.length LC _n
        [ "$_n" = 0 ] || return 9
        data.array.push LC old
    }
    assert_ok '_f'
    assert_ok '_f' "a second call starts empty too"
}

test_does_not_touch_a_global_of_the_same_name() {
    skip_on "sh" "data.array.local is global in sh" && return 0
    data.array.global GL outer
    _f() { data.array.local GL; data.array.push GL inner; }
    _f
    data.array.join GL , R
    assert_eq outer "$R"
}

test_several_names() {
    _f() {
        data.array.local LA LB
        data.array.push LA a; data.array.push LB b
        data.array.get LA 0 R1; data.array.get LB 0 R2
    }
    _f
    assert_eq a "$R1"; assert_eq b "$R2"
}

test_perf() {
    _f() { data.array.local LP; data.array.push LP v; }
    case $TEST_SHELL in
        sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 '_f' 'data.array.local + data.array.push in a function'
}
