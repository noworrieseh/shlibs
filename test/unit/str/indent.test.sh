# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.indent

test_every_line() { str.indent "a
b" '  ' v; assert_eq "  a
  b" "$v"; }
test_blank_lines_are_left_alone() { str.indent "a

 
b" '> ' v; assert_eq "> a

 
> b" "$v"; }
test_trailing_newline_is_kept() { str.indent "a
" '# ' v; assert_eq "# a
" "$v"; }
test_prefix_is_literal() { str.indent "a" '$x\*' v; assert_eq '$x\*a' "$v"; }
test_bad_arguments() { assert_rc 2 "str.indent a"; assert_rc 2 "str.indent a b 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    T="one
two
three"
    assert_perf 250 500 'str.indent "$T" "  " v'
}
