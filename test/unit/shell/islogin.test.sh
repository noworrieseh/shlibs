# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.islogin

test_script_is_not_a_login_shell() {
    assert_fails "shell.islogin"
}

test_login_shell() {
    printf '. "%s/shlibs"\nshlibs.import shell.islogin\nshell.islogin && echo login\n' "$TEST_ROOT" > s.sh
    case $TEST_SHELL in
        zsh)   out=$(zsh -l s.sh 2>/dev/null) ;;
        bash3) out=$(/bin/bash -l s.sh 2>/dev/null) ;;
        dash)    return 0 ;;   # dash accepts -l but cannot report a login shell
        *)     out=$(bash -l s.sh 2>/dev/null) ;;
    esac
    assert_eq login "$out"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 1000 'shell.islogin'
}
