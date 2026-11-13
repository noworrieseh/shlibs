# import: str.trimquotes

test_removes_single_and_double_quotes() { assert_out "its q" "str.trimquotes \"it's \\\"q\\\"\""; }
test_no_quotes_unchanged() { assert_out "abc" "str.trimquotes abc"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=250 ;;   # portable default: about 50 us on macOS
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 "str.trimquotes \"it's 'q'\""
}
