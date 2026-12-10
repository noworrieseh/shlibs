# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.option.disable
# import: shell.option.done
# import: shell.option.enable

# noglob is a set -o option in every shell (zsh has it too) and reads as $- f in bash and sh
glob_off() { case $TEST_SHELL in zsh) [[ -o noglob ]] ;; *) case $- in *f*) return 0 ;; esac; return 1 ;; esac; }

test_turns_an_option_off() {
    set -o noglob
    shell.option.disable noglob
    glob_off && fail "noglob should be off"
    shell.option.done
    glob_off || fail "noglob should be on again"
    set +o noglob
}

test_an_option_that_was_off_stays_off() {
    set +o noglob
    shell.option.disable noglob
    shell.option.done
    glob_off && fail "noglob was off before and must stay off"
    return 0
}

test_a_shopt_option() {
    case $TEST_SHELL in bash|bash3) ;; *) skip_on all "only bash has shopt" && return 0 ;; esac
    shopt -s extglob
    shell.option.disable extglob
    shopt -q extglob && fail "extglob should be off"
    shell.option.done
    shopt -q extglob || fail "extglob should be on again"
}

test_several_options_in_one_group() {
    set -o noglob
    set -o noclobber
    shell.option.disable noglob noclobber
    glob_off && fail "noglob should be off"
    t_option_on noclobber && fail "noclobber should be off"
    shell.option.done
    glob_off || fail "noglob should be on again"
    t_option_on noclobber || fail "noclobber should be on again"
    set +o noglob
    set +o noclobber
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh takes setopt names and reports differently" && return 0
    assert_rc 1 'shell.option.disable no_such_option_xyz'
    assert_rc 1 'shell.option.done' "nothing was pushed"
}

test_no_working_variable_is_left() {
    shell.option.disable noglob
    shell.option.done
    assert_no_vars __sop_
    assert_no_vars __sod_
}

test_perf() {
    # 60-240 us
    assert_perf 1000 500 'shell.option.disable noglob; shell.option.done' 'shell.option.disable + shell.option.done'
}
