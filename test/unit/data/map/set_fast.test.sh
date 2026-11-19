# import: data.map

setup() { data.map.global T; }
teardown() { data.map.undeclare T; }

test_sets_like_set() {
    data.map.set_fast T color blue
    data.map.set_fast T 'a b$(touch x)]*' 'v $(touch y)'
    data.map.get T color v; assert_eq blue "$v"
    data.map.get T 'a b$(touch x)]*' v; assert_eq 'v $(touch y)' "$v"
    assert_no_file x
    assert_no_file y
    data.map.set_fast T color red
    data.map.get T color v; assert_eq red "$v"
}

test_perf() {
    case $TEST_SHELL in
        bash3|sh) assert_perf 250 500 'data.map.set_fast T color blue' ;;   # the checked data.map.set: 44 us
        *) assert_perf 50 500 'data.map.set_fast T color blue' ;;           # 3-6 us (bash 5, zsh)
    esac
}
