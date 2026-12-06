# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: var.set

test_assigns() {
    var.set color blue
    assert_eq 0 "$?"
    assert_eq blue "$color"
}

test_overwrites() {
    color=red
    var.set color blue
    assert_eq blue "$color"
}

test_empty_value() {
    color=red
    var.set color ''
    assert_eq '' "$color"
}

test_value_is_never_evaluated() {
    var.set v '$(touch ran) `touch ran2` $HOME *'
    assert_eq '$(touch ran) `touch ran2` $HOME *' "$v"
    assert_no_file ran
    assert_no_file ran2
}

test_spaces_and_newlines_survive() {
    _e="a  b
c "
    var.set v "$_e"
    assert_eq "$_e" "$v"
}

test_assigns_a_callers_local() {
    f() { local mine=before; var.set mine after; echo "$mine"; }
    assert_out after 'f'
    assert_eq '' "${mine-}" "the global was not touched"
}

test_from_a_function_assigns_the_global() {
    g() { var.set fromfn yes; }
    g
    assert_eq yes "$fromfn"
}

test_bad_names_are_status_2() {
    assert_rc 2 'var.set 1bad x'
    assert_rc 2 'var.set "" x'
    assert_rc 2 "var.set 'x;touch ran' y"
    assert_no_file ran
}

test_argument_count_is_status_2() {
    assert_rc 2 'var.set color'
    assert_rc 2 'var.set color a b'
    assert_rc 2 'var.set'
}

# bash 4.4+ and zsh check first: status 1, value unchanged, and the caller carries on.
# The portable default (bash 3.2, sh) cannot see read-only cheaply and gets the shell's own error (sh
# exits), so there it runs in a subshell and must only fail and leave the value alone.
test_read_only() {
    RO=fixed
    # zsh: readonly in a function would make a new local RO; -g marks the global
    case $TEST_SHELL in zsh) typeset -gr RO ;; *) readonly RO ;; esac
    case $TEST_SHELL in
        bash|zsh)
            f() { var.set RO other; echo "after $?"; }
            run 'f; echo next'
            assert_eq "after 1
next" "$OUTL"
            ;;
        *)
            ( var.set RO other ) 2>/dev/null && fail "assigned a read-only variable"
            ;;
    esac
    assert_eq fixed "$RO"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 200 'var.set color blue'
}
