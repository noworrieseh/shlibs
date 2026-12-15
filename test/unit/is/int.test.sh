# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.int

test_integers() { for n in 0 7 42 -1 +3 007 -0; do assert_ok "is.int $n" "$n"; done; }
test_not_integers() { for n in '' - + 1.5 1e3 0x10 ' 1' '1 ' 1a ++1 -+1 '٣'; do assert_fails "is.int '$n'" "[$n]"; done; }
test_output_variable_is_the_arithmetic_value() {
    is.int 007 v;  assert_eq 7 "$v" "no octal"
    is.int +12 v;  assert_eq 12 "$v"
    is.int -0 v;   assert_eq 0 "$v"
    is.int -010 v; assert_eq -10 "$v"
    is.int 000 v;  assert_eq 0 "$v"
}
test_output_variable_is_empty_on_failure() { v=x; is.int abc v; assert_eq '' "$v"; }
test_bad_output_variable_name() { assert_rc 2 "is.int 1 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 27 us
    assert_perf 250 500 "is.int -0042 v"
}
