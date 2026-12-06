# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.isint

test_integers() { for n in 0 7 42 -1 +3 007 -0; do assert_ok "str.isint $n" "$n"; done; }
test_not_integers() { for n in '' - + 1.5 1e3 0x10 ' 1' '1 ' 1a ++1 -+1 '٣'; do assert_fails "str.isint '$n'" "[$n]"; done; }
test_output_variable_is_the_arithmetic_value() {
    str.isint 007 v;  assert_eq 7 "$v" "no octal"
    str.isint +12 v;  assert_eq 12 "$v"
    str.isint -0 v;   assert_eq 0 "$v"
    str.isint -010 v; assert_eq -10 "$v"
    str.isint 000 v;  assert_eq 0 "$v"
}
test_output_variable_is_empty_on_failure() { v=x; str.isint abc v; assert_eq '' "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.isint 1 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 27 us
    assert_perf 250 500 "str.isint -0042 v"
}
