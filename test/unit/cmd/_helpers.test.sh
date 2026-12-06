# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd._helpers

t() { __cmd_takevar "$@"; r=$?; printf '%s|%s|%s' "$r" "$__cmd_var" "$__cmd_shift"; }

test_takevar() {
    assert_eq '0|v|2' "$(t --var v -l f)"
    assert_eq '0|v|1' "$(t --var=v -l f)"
    assert_eq '0||0' "$(t -l f)"
    assert_eq '2||2' "$(t --var 'bad name' f | sed 's/bad name//')"
    assert_eq '2||0' "$(t --var)"
}

test_binary_keeps_trailing_newlines() {
    __cmd_binary out printf 'a\n\n'
    assert_eq "$(printf 'a\n\nX')" "${out}X"
    __cmd_binary out sh -c 'exit 3'
    assert_eq 3 $?
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 500 '__cmd_takevar --var v -l f'
}
