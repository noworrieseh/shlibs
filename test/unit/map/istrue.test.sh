# import: map

setup() { map.declare T; map.set T a true; map.set T b false; map.set T e ""; map.set T c ' true'; map.set T u 'TRUE'; }

test_true_value() { assert_ok 'map.istrue T a'; }
test_false_value() { assert_rc 1 'map.istrue T b'; }
test_missing_key() { assert_rc 1 'map.istrue T nosuch'; }
test_empty_value() { assert_rc 1 'map.istrue T e'; }
test_only_the_exact_word() {
    assert_rc 1 'map.istrue T c'
    assert_rc 1 'map.istrue T u'
}
test_alias_on_the_map() { assert_ok 'T.istrue a'; }
test_wrong_arguments() {
    assert_rc 2 'map.istrue T'
    assert_rc 2 'map.istrue T a true'
    assert_rc 2 "map.istrue 'bad name' a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'map.istrue T a'
}
