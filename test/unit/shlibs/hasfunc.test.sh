# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.hasfunc

test_function_present() {
    printf 'foo() { :; }\n' > f.sh
    assert_ok 'shlibs.hasfunc f.sh foo'
}

test_function_absent() {
    printf 'foo() { :; }\n' > f.sh
    assert_rc 1 'shlibs.hasfunc f.sh baz'
}

# ---- performance ------------------------------------------------------------

# Starts a shell to source the file.
test_perf() {
    printf 'foo() { :
    }\n' > f.sh
    case $TEST_SHELL in
        zsh) _budget=25000 ;;   # about 3.7 ms on macOS
        *) _budget=50000 ;;   # about 11 ms on macOS: bash forks more than zsh here
    esac
    assert_perf "$_budget" 5 'shlibs.hasfunc f.sh foo'
}
