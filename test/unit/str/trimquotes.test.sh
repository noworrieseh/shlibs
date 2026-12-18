# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.trimquotes

test_removes_single_and_double_quotes() { assert_out "its q" "str.trimquotes \"it's \\\"q\\\"\""; }
test_no_quotes_unchanged() { assert_out "abc" "str.trimquotes abc"; }

test_only_quotes() { assert_out "" "str.trimquotes \"'\\\"'\""; }
test_output_variable() { str.trimquotes "it's" v; assert_eq its "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.trimquotes a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;   # portable default: about 50 us on macOS
        *) _budget=50 ;;
    esac
    assert_perf "$_budget" 500 "str.trimquotes \"it's 'q'\" v"
}
