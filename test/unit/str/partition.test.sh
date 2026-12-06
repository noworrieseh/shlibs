# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.partition

test_first_delimiter() { str.partition key=val=x = k v; assert_eq 0 $?; assert_eq key "$k"; assert_eq val=x "$v"; }
test_multi_character_delimiter() { str.partition 'a::b::c' :: k v; assert_eq a "$k"; assert_eq 'b::c' "$v"; }
test_empty_sides() { str.partition '=x' = k v; assert_eq '' "$k"; assert_eq x "$v"; str.partition 'x=' = k v; assert_eq x "$k"; assert_eq '' "$v"; }
test_not_found() { str.partition abc = k v; assert_eq 1 $?; assert_eq abc "$k"; assert_eq '' "$v"; }
test_delimiter_is_literal() { str.partition 'a*b' '*' k v; assert_eq a "$k"; assert_eq b "$v"; }
test_bad_arguments() {
    assert_rc 2 "str.partition a = k"
    assert_rc 2 "str.partition a '' k v"
    assert_rc 2 "str.partition a = 'bad name' v"
    assert_rc 2 "str.partition a = k 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 45 us (two assignments)
    assert_perf 250 500 "str.partition key=value = k v"
}
