# import: shlibs.optionuse shlibs.optiondone

# an option that is off by default, and how to read it, per shell.  POSIX sh has only set -o
# options: notify is off by default and, unlike noclobber or noglob, does not change how the
# harness's own redirections and word lists behave.
opt_name() { case $TEST_SHELL in zsh) echo extendedglob ;; sh) echo notify ;; *) echo extglob ;; esac; }
opt_on() {
    case $TEST_SHELL in
        zsh) [[ -o extendedglob ]] ;;
        sh)  case "$(set +o)" in *"set -o notify"*) return 0 ;; esac; return 1 ;;
        *)   shopt -q extglob ;;
    esac
}
opt_off_now() {
    case $TEST_SHELL in
        zsh) unsetopt extendedglob ;;
        sh)  set +o notify ;;
        *)   shopt -u extglob ;;
    esac
}
opt_on_now() {
    case $TEST_SHELL in
        zsh) setopt extendedglob ;;
        sh)  set -o notify ;;
        *)   shopt -s extglob ;;
    esac
}

test_enables_an_option_that_was_off() {
    opt_off_now
    run "shlibs.optionuse $(opt_name)"
    opt_on || fail "option should be on after shlibs.optionuse"
}

test_optiondone_restores_it() {
    opt_off_now
    run "shlibs.optionuse $(opt_name)"
    run shlibs.optiondone
    opt_on && fail "option should be off again after shlibs.optiondone"
    return 0
}

test_an_option_that_was_on_stays_on() {
    opt_on_now
    run "shlibs.optionuse $(opt_name)"
    run shlibs.optiondone
    opt_on || fail "option was on before and must stay on"
    return 0
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh shlibs.optionuse takes setopt names and reports differently" && return 0
    assert_rc 1 'shlibs.optionuse no_such_option_xyz'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    o=$(opt_name)
    case $TEST_SHELL in
        sh) _budget=2500 _n=50 ;;   # portable default: one subshell for $(set +o), about 630 us on macOS
        *) _budget=250 _n=500 ;;
    esac
    assert_perf "$_budget" "$_n" 'shlibs.optionuse $o; shlibs.optiondone' 'optionuse + optiondone'
}

test_shopt_names_are_unknown_in_posix_sh() {
    case $TEST_SHELL in sh) ;; *) skip_on all "only POSIX sh lacks shopt" && return 0 ;; esac
    assert_rc 1 'shlibs.optionuse extglob'
    assert_rc 1 'shlibs.optiondone'                 # nothing was pushed
}

test_nested_groups_restore_in_order() {
    opt_off_now
    shlibs.optionuse "$(opt_name)"
    shlibs.optionuse "$(opt_name)"
    shlibs.optiondone
    opt_on || fail "the outer optionuse must still be in force"
    shlibs.optiondone
    opt_on && fail "option should be off after both shlibs.optiondone"
    return 0
}
