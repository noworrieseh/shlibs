# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.option.enable
# import: shell.option.done
# import: shell.option.disable

# an option that is off by default, and how to read it, per shell.  POSIX sh and ksh have only set -o
# options: notify is off by default and, unlike noclobber or noglob, does not change how the
# harness's own redirections and word lists behave.
opt_name() { case $TEST_SHELL in zsh) echo extendedglob ;; dash|ksh) echo notify ;; *) echo extglob ;; esac; }
opt_on() {
    case $TEST_SHELL in
        zsh) [[ -o extendedglob ]] ;;
        dash|ksh) t_option_on notify ;;
        *)   shopt -q extglob ;;
    esac
}
opt_off_now() {
    case $TEST_SHELL in
        zsh) unsetopt extendedglob ;;
        dash|ksh) set +o notify ;;
        *)   shopt -u extglob ;;
    esac
}
opt_on_now() {
    case $TEST_SHELL in
        zsh) setopt extendedglob ;;
        dash|ksh) set -o notify ;;
        *)   shopt -s extglob ;;
    esac
}

test_enables_an_option_that_was_off() {
    opt_off_now
    run "shell.option.enable $(opt_name)"
    opt_on || fail "option should be on after shell.option.enable"
}

test_done_restores_it() {
    opt_off_now
    run "shell.option.enable $(opt_name)"
    run shell.option.done
    opt_on && fail "option should be off again after shell.option.done"
    return 0
}

test_an_option_that_was_on_stays_on() {
    opt_on_now
    run "shell.option.enable $(opt_name)"
    run shell.option.done
    opt_on || fail "option was on before and must stay on"
    return 0
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh shell.option.enable takes setopt names and reports differently" && return 0
    assert_rc 1 'shell.option.enable no_such_option_xyz'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    o=$(opt_name)
    case $TEST_SHELL in
        dash) _budget=1000 _n=500 ;;  # notify read from $-: 140 us (it used to fork $(set +o): about 630 us)
        *) _budget=1000 _n=500 ;;  # 120-215 us (bash: extglob, a shopt name)
    esac
    assert_perf "$_budget" "$_n" 'shell.option.enable $o; shell.option.done' 'shell.option.enable + shell.option.done'
}

test_shopt_names_are_unknown_in_posix_sh() {
    case $TEST_SHELL in dash|ksh) ;; *) skip_on all "only dash and ksh lack shopt" && return 0 ;; esac
    assert_rc 1 'shell.option.enable extglob'
    assert_rc 1 'shell.option.done'                 # nothing was pushed
}

test_nested_groups_restore_in_order() {
    opt_off_now
    shell.option.enable "$(opt_name)"
    shell.option.enable "$(opt_name)"
    shell.option.done
    opt_on || fail "the outer shell.option.enable must still be in force"
    shell.option.done
    opt_on && fail "option should be off after both shell.option.done"
    return 0
}

test_no_working_variable_is_left() {
    shell.option.enable "$(opt_name)"
    shell.option.done
    assert_no_vars __ou_
    assert_no_vars __od_
    assert_no_vars __sop_
    assert_no_vars __sod_
}

test_an_option_without_a_letter() {
    # pipefail has no one-letter form: the default reads it from $(set +o).  dash has no pipefail.
    skip_on dash "dash has no pipefail option" && return 0
    case $TEST_SHELL in zsh) skip_on zsh "setopt names" && return 0 ;; esac
    set +o pipefail
    shell.option.enable pipefail
    t_option_on pipefail || fail "pipefail should be on"
    shell.option.done
    t_option_on pipefail && fail "pipefail should be off again"
    return 0
}

test_a_failed_group_changes_nothing() {
    skip_on "zsh" "zsh takes setopt names" && return 0
    set +o noglob
    assert_rc 1 'shell.option.enable noglob no_such_option_xyz'
    glob_off || fail "noglob was turned on by a group that failed"
    assert_rc 1 'shell.option.done' "nothing was pushed"
}

glob_off() { case $TEST_SHELL in zsh) [[ ! -o noglob ]] ;; *) case $- in *f*) return 1 ;; esac ;; esac; }

test_enable_and_disable_nest() {
    set +o noglob
    shell.option.enable noglob
    shell.option.disable noglob
    glob_off || fail "noglob should be off inside"
    shell.option.done
    glob_off && fail "noglob should be on again (the outer group)"
    shell.option.done
    glob_off || fail "noglob should be off after both"
    return 0
}
