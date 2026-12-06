# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math.int64fix
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_fix() {
    data.array.declare A 1 -9223372036854775808 -9223372036854775807 0 -9223372036854775808
    math.int64fix A
    assert_eq "1|(-9223372036854775807-1)|-9223372036854775807|0|(-9223372036854775807-1)|" "$(contents A)"
    data.array.get A 1 v; assert_eq 1 $(( $v < 0 && $v - 1 > 0 )) "reads back"
}
test_unchanged() { data.array.declare A 5 -5 x ''; math.int64fix A; assert_eq "5|-5|x||" "$(contents A)"; }
test_empty() { data.array.declare A; math.int64fix A; data.array.length A n; assert_eq 0 "$n"; }
test_errors() { assert_rc 2 'math.int64fix'; assert_rc 2 'math.int64fix "bad name"'; }
test_perf() { data.array.declare A 1 2 3 4 5 6 7 8; assert_perf 1000 200 'math.int64fix A'; }
