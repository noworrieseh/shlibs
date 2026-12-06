# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.optionenable shlibs.optiondone
# import: shlibs.optiondisable

# an option that is off by default, and how to read it, per shell.  POSIX sh and ksh have only set -o
# options: notify is off by default and, unlike noclobber or noglob, does not change how the
# harness's own redirections and word lists behave.
opt_name() { case $TEST_SHELL in zsh) echo extendedglob ;; sh|ksh) echo notify ;; *) echo extglob ;; esac; }
opt_on() {
    case $TEST_SHELL in
        zsh) [[ -o extendedglob ]] ;;
        sh|ksh) t_option_on notify ;;
        *)   shopt -q extglob ;;
    esac
}
opt_off_now() {
    case $TEST_SHELL in
        zsh) unsetopt extendedglob ;;
        sh|ksh) set +o notify ;;
        *)   shopt -u extglob ;;
    esac
}
opt_on_now() {
    case $TEST_SHELL in
        zsh) setopt extendedglob ;;
        sh|ksh) set -o notify ;;
        *)   shopt -s extglob ;;
    esac
}

test_enables_an_option_that_was_off() {
    opt_off_now
    run "shlibs.optionenable $(opt_name)"
    opt_on || fail "option should be on after shlibs.optionenable"
}

test_optiondone_restores_it() {
    opt_off_now
    run "shlibs.optionenable $(opt_name)"
    run shlibs.optiondone
    opt_on && fail "option should be off again after shlibs.optiondone"
    return 0
}

test_an_option_that_was_on_stays_on() {
    opt_on_now
    run "shlibs.optionenable $(opt_name)"
    run shlibs.optiondone
    opt_on || fail "option was on before and must stay on"
    return 0
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh shlibs.optionenable takes setopt names and reports differently" && return 0
    assert_rc 1 'shlibs.optionenable no_such_option_xyz'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    o=$(opt_name)
    case $TEST_SHELL in
        sh) _budget=1000 _n=500 ;;  # notify read from $-: 140 us (it used to fork $(set +o): about 630 us)
        *) _budget=1000 _n=500 ;;  # 120-215 us (bash: extglob, a shopt name)
    esac
    assert_perf "$_budget" "$_n" 'shlibs.optionenable $o; shlibs.optiondone' 'optionenable + optiondone'
}

test_shopt_names_are_unknown_in_posix_sh() {
    case $TEST_SHELL in sh|ksh) ;; *) skip_on all "only POSIX sh and ksh lack shopt" && return 0 ;; esac
    assert_rc 1 'shlibs.optionenable extglob'
    assert_rc 1 'shlibs.optiondone'                 # nothing was pushed
}

test_nested_groups_restore_in_order() {
    opt_off_now
    shlibs.optionenable "$(opt_name)"
    shlibs.optionenable "$(opt_name)"
    shlibs.optiondone
    opt_on || fail "the outer optionuse must still be in force"
    shlibs.optiondone
    opt_on && fail "option should be off after both shlibs.optiondone"
    return 0
}

test_no_working_variable_is_left() {
    shlibs.optionenable "$(opt_name)"
    shlibs.optiondone
    assert_no_vars __ou_
    assert_no_vars __od_
    assert_no_vars __sop_
    assert_no_vars __sod_
}

test_an_option_without_a_letter() {
    # pipefail has no one-letter form: the default reads it from $(set +o).  dash has no pipefail.
    skip_on sh "dash has no pipefail option" && return 0
    case $TEST_SHELL in zsh) skip_on zsh "setopt names" && return 0 ;; esac
    set +o pipefail
    shlibs.optionenable pipefail
    t_option_on pipefail || fail "pipefail should be on"
    shlibs.optiondone
    t_option_on pipefail && fail "pipefail should be off again"
    return 0
}

test_a_failed_group_changes_nothing() {
    skip_on "zsh" "zsh takes setopt names" && return 0
    set +o noglob
    assert_rc 1 'shlibs.optionenable noglob no_such_option_xyz'
    glob_off || fail "noglob was turned on by a group that failed"
    assert_rc 1 'shlibs.optiondone' "nothing was pushed"
}

glob_off() { case $TEST_SHELL in zsh) [[ ! -o noglob ]] ;; *) case $- in *f*) return 1 ;; esac ;; esac; }

test_enable_and_disable_nest() {
    set +o noglob
    shlibs.optionenable noglob
    shlibs.optiondisable noglob
    glob_off || fail "noglob should be off inside"
    shlibs.optiondone
    glob_off && fail "noglob should be on again (the outer group)"
    shlibs.optiondone
    glob_off || fail "noglob should be off after both"
    return 0
}
