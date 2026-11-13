# import: str.lower

test_lowercases() { assert_out "hello world" "str.lower 'HeLLo WORLD'"; }
test_already_lower() { assert_out "abc" "str.lower abc"; }
test_empty() { assert_out "" "str.lower ''"; }
test_digits_and_punctuation_unchanged() { assert_out "a1-b_2" "str.lower 'A1-B_2'"; }

# ---- performance ------------------------------------------------------------

# bash3 has no ${x,,}: the portable default pipes through tr, one fork.
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=5000 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 "str.lower 'HeLLo WORLD'"
}
