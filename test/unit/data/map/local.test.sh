# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

test_a_map_inside_the_function() {
    _f() {
        data.map.local LM
        data.map.set LM color blue
        data.map.set LM 'a b' 'x y'
        data.map.get LM color R1
        data.map.get LM 'a b' R2
        data.map.ismap LM
    }
    assert_ok '_f'
    _f; assert_eq blue "$R1"; assert_eq 'x y' "$R2"
}

test_scope() {
    _f() { data.map.local LS; data.map.set LS k v; }
    _f
    case $TEST_SHELL in
        bash3|sh|ksh)
            # no associative arrays (ksh runs the same emulation): the map is global there (see lib/data/map/local)
            assert_ok 'data.map.ismap LS' ;;
        *)
            assert_rc 1 'data.map.ismap LS' "gone after the function returns" ;;
    esac
}

test_each_call_starts_empty() {
    _f() {
        data.map.local LC
        data.map.has LC old && return 9
        data.map.set LC old x
    }
    assert_ok '_f'
    assert_ok '_f' "a second call starts empty too"
}

test_does_not_touch_a_global_of_the_same_name() {
    skip_on "bash3 sh ksh" "data.map.local is global in bash 3, sh and ksh (the portable emulation)" && return 0
    data.map.global GL
    data.map.set GL k outer
    _f() { data.map.local GL; data.map.set GL k inner; }
    _f
    data.map.get GL k R
    assert_eq outer "$R"
}

test_several_names() {
    _f() {
        data.map.local LA LB
        data.map.set LA k a; data.map.set LB k b
        data.map.get LA k R1; data.map.get LB k R2
    }
    _f
    assert_eq a "$R1"; assert_eq b "$R2"
}

test_perf() {
    _f() { data.map.local LP; data.map.set LP k v; }
    case $TEST_SHELL in
        # bash 3.2 emulates the map with ordinary variables and hashes keys in the C locale; measured
        # 300 us here for local + set, where bash 5 and zsh take 35 to 45 us.
        bash3) _budget=500 ;;
        sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 '_f' 'data.map.local + data.map.set in a function'
}
