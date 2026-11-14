# import: str.upper

test_uppercases() { assert_out "HELLO WORLD" "str.upper 'HeLLo world'"; }
test_already_upper() { assert_out "ABC" "str.upper ABC"; }
test_empty() { assert_out "" "str.upper ''"; }
test_digits_and_punctuation_unchanged() { assert_out "A1-B_2" "str.upper 'a1-b_2'"; }

test_output_variable() { str.upper 'HeLLo' v; assert_eq HELLO "$v"; }
test_output_variable_keeps_trailing_newlines() { str.upper "a
" v; assert_eq "A
" "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.upper a 'bad name'"; }

# ---- performance ------------------------------------------------------------

# bash3 has no ${x^^}: the portable default pipes through tr, one fork.
test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=5000 ;;
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 200 "str.upper 'HeLLo world' v"
}
