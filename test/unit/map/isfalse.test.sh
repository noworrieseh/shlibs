# import: map

setup() { map.declare T; map.set T a false; map.set T b true; map.set T e ""; map.set T c ' false'; map.set T u 'FALSE'; }

test_false_value() { assert_ok 'map.isfalse T a'; }
test_true_value() { assert_rc 1 'map.isfalse T b'; }
test_missing_key() { assert_rc 1 'map.isfalse T nosuch'; }
test_empty_value() { assert_rc 1 'map.isfalse T e'; }
test_only_the_exact_word() {
    assert_rc 1 'map.isfalse T c'
    assert_rc 1 'map.isfalse T u'
}
test_alias_on_the_map() { assert_ok 'T.isfalse a'; }
test_wrong_arguments() {
    assert_rc 2 'map.isfalse T'
    assert_rc 2 'map.isfalse T a false'
    assert_rc 2 "map.isfalse 'bad name' a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'map.isfalse T a'
}
