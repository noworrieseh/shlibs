# import: map

test_a_map_inside_the_function() {
    _f() {
        map.local LM
        map.set LM color blue
        map.set LM 'a b' 'x y'
        map.get LM color R1
        map.get LM 'a b' R2
        map.ismap LM
    }
    assert_ok '_f'
    _f; assert_eq blue "$R1"; assert_eq 'x y' "$R2"
}

test_scope() {
    _f() { map.local LS; map.set LS k v; }
    _f
    case $TEST_SHELL in
        bash3|sh)
            # no associative arrays: the emulated map is global there (see lib/map/local)
            assert_ok 'map.ismap LS' ;;
        *)
            assert_rc 1 'map.ismap LS' "gone after the function returns" ;;
    esac
}

test_each_call_starts_empty() {
    _f() {
        map.local LC
        map.has LC old && return 9
        map.set LC old x
    }
    assert_ok '_f'
    assert_ok '_f' "a second call starts empty too"
}

test_does_not_touch_a_global_of_the_same_name() {
    skip_on "bash3 sh" "map.local is global in bash 3 and sh" && return 0
    map.global GL
    map.set GL k outer
    _f() { map.local GL; map.set GL k inner; }
    _f
    map.get GL k R
    assert_eq outer "$R"
}

test_several_names() {
    _f() {
        map.local LA LB
        map.set LA k a; map.set LB k b
        map.get LA k R1; map.get LB k R2
    }
    _f
    assert_eq a "$R1"; assert_eq b "$R2"
}

test_perf() {
    _f() { map.local LP; map.set LP k v; }
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 '_f' 'map.local + map.set in a function'
}
