# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.getfunc

test_lists_functions_defined_by_a_file() {
    printf 'foo() { :; }\nbar() { :; }\n' > f.sh
    run 'shlibs.getfunc f.sh'
    assert_contains "$OUT" foo
    assert_contains "$OUT" bar
}

test_file_without_functions() {
    echo 'X=1' > g.sh
    run 'shlibs.getfunc g.sh'
    assert_empty "$OUTL"
}

# ---- performance ------------------------------------------------------------

# Starts a shell to source the file.
test_perf() {
    printf 'foo() { :
    }\n' > f.sh
    case $TEST_SHELL in
        zsh) _budget=25000 ;;   # about 3.6 ms on macOS
        *) _budget=50000 ;;   # about 11 ms on macOS: bash forks more than zsh here
    esac
    assert_perf "$_budget" 5 'shlibs.getfunc f.sh'
}
