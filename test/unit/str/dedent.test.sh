# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.dedent

test_common_indent() {
    str.dedent "    a
      b
    c" v
    assert_eq "a
  b
c" "$v"
}
test_blank_lines_are_ignored_and_emptied() {
    str.dedent "  a

     
  b" v
    assert_eq "a


b" "$v"
}
test_trailing_newline_is_kept() { str.dedent "  a
  b
" v; assert_eq "a
b
" "$v"; }
test_tabs_and_spaces_differ() {
    T=$(printf '\t')
    str.dedent "${T}a
  b" v
    assert_eq "${T}a
  b" "$v"
    str.dedent "${T} a
${T}b" v
    assert_eq " a
b" "$v"
}
test_nothing_in_common() { str.dedent "a
  b" v; assert_eq "a
  b" "$v"; }
test_single_line_and_empty() { assert_out "x y" "str.dedent '   x y'"; assert_out "" "str.dedent ''"; }
test_bad_output_variable_name() { assert_rc 2 "str.dedent a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    T="    usage: prog [options]
      -h  help
      -v  verbose
"
    assert_perf 1000 200 'str.dedent "$T" v'
}
