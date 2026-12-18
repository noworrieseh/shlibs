# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.date.format

test_format() {
    net.http.date.format 784111777 v; assert_eq 'Sun, 06 Nov 1994 08:49:37 GMT' "$v"
    net.http.date.format 0 v; assert_eq 'Thu, 01 Jan 1970 00:00:00 GMT' "$v"
    net.http.date.format 1709251199 v; assert_eq 'Thu, 29 Feb 2024 23:59:59 GMT' "$v" "leap day"
    assert_out 'Sun, 06 Nov 1994 08:49:37 GMT' 'net.http.date.format 784111777'
}
test_bad_arguments() { assert_rc 2 "net.http.date.format"; assert_rc 2 "net.http.date.format x v"; assert_rc 2 "net.http.date.format 0 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=5000 ;;   # about 1.3 ms: time.partsutc and data.array.get in sh code
        *) _budget=2500 ;;    # about 0.5 ms
    esac
    assert_perf "$_budget" 200 'net.http.date.format 784111777 v'
}