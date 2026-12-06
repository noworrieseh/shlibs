# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.optiondisable shlibs.optiondone
# import: shlibs.optionenable

# noglob is a set -o option in every shell (zsh has it too) and reads as $- f in bash and sh
glob_off() { case $TEST_SHELL in zsh) [[ -o noglob ]] ;; *) case $- in *f*) return 0 ;; esac; return 1 ;; esac; }

test_turns_an_option_off() {
    set -o noglob
    shlibs.optiondisable noglob
    glob_off && fail "noglob should be off"
    shlibs.optiondone
    glob_off || fail "noglob should be on again"
    set +o noglob
}

test_an_option_that_was_off_stays_off() {
    set +o noglob
    shlibs.optiondisable noglob
    shlibs.optiondone
    glob_off && fail "noglob was off before and must stay off"
    return 0
}

test_a_shopt_option() {
    case $TEST_SHELL in bash|bash3) ;; *) skip_on all "only bash has shopt" && return 0 ;; esac
    shopt -s extglob
    shlibs.optiondisable extglob
    shopt -q extglob && fail "extglob should be off"
    shlibs.optiondone
    shopt -q extglob || fail "extglob should be on again"
}

test_several_options_in_one_group() {
    set -o noglob
    set -o noclobber
    shlibs.optiondisable noglob noclobber
    glob_off && fail "noglob should be off"
    t_option_on noclobber && fail "noclobber should be off"
    shlibs.optiondone
    glob_off || fail "noglob should be on again"
    t_option_on noclobber || fail "noclobber should be on again"
    set +o noglob
    set +o noclobber
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh takes setopt names and reports differently" && return 0
    assert_rc 1 'shlibs.optiondisable no_such_option_xyz'
    assert_rc 1 'shlibs.optiondone' "nothing was pushed"
}

test_no_working_variable_is_left() {
    shlibs.optiondisable noglob
    shlibs.optiondone
    assert_no_vars __sop_
    assert_no_vars __sod_
}

test_perf() {
    # 60-240 us
    assert_perf 1000 500 'shlibs.optiondisable noglob; shlibs.optiondone' 'optiondisable + optiondone'
}
