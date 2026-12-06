# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.replaceallsub_fast

rf() { V=$1; str.replaceallsub_fast V "$2" "$3"; RC=$?; }

# the same replacement as str.replaceallsub (replaceallsub.test.sh has the full set)
test_replaces_every_occurrence() { rf a-b-c - +; assert_eq 0 "$RC"; assert_eq a+b+c "$V"; }
test_sub_and_replacement_are_literal() {
    rf 'a[b]*c' '[b]*' X;  assert_eq aXc "$V"
    rf abab b '&\1';       assert_eq 'a&\1a&\1' "$V"
    rf '#a#' '#' X;        assert_eq XaX "$V"
}
test_non_overlapping() { rf aaa aa X; assert_eq Xa "$V"; }
test_no_occurrence_returns_1() { rf abc z X; assert_eq 1 "$RC"; assert_eq abc "$V"; rf abc '' X; assert_eq 1 "$RC"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # a few microseconds less than str.replaceallsub: no argument count or name check
    assert_perf 200 500 "V=a-b-c-d; str.replaceallsub_fast V - +"
}
