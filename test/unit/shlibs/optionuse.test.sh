# import: shlibs.optionuse shlibs.optiondone

# an option that is off by default, and how to read it, per shell
opt_name() { case $TEST_SHELL in zsh) echo extendedglob ;; *) echo extglob ;; esac; }
opt_on() {
    case $TEST_SHELL in
        zsh) [[ -o extendedglob ]] ;;
        *)   shopt -q extglob ;;
    esac
}
opt_off_now() {
    case $TEST_SHELL in
        zsh) unsetopt extendedglob ;;
        *)   shopt -u extglob ;;
    esac
}
opt_on_now() {
    case $TEST_SHELL in
        zsh) setopt extendedglob ;;
        *)   shopt -s extglob ;;
    esac
}

test_enables_an_option_that_was_off() {
    xfail_on "bash3" "no optionuse for bash3 (only optionuse.bash, .zsh and .ksh exist)"
    opt_off_now
    run "optionuse $(opt_name)"
    opt_on || fail "option should be on after optionuse"
}

test_optiondone_restores_it() {
    xfail_on "bash3" "no optionuse for bash3 (only optionuse.bash, .zsh and .ksh exist)"
    opt_off_now
    run "optionuse $(opt_name)"
    run optiondone
    opt_on && fail "option should be off again after optiondone"
    return 0
}

test_an_option_that_was_on_stays_on() {
    xfail_on "bash3" "no optionuse for bash3 (only optionuse.bash, .zsh and .ksh exist)"
    opt_on_now
    run "optionuse $(opt_name)"
    run optiondone
    opt_on || fail "option was on before and must stay on"
    return 0
}

test_unknown_option_fails() {
    skip_on "zsh" "zsh optionuse takes setopt names and reports differently" && return 0
    xfail_on "bash3" "no optionuse for bash3 (only optionuse.bash, .zsh and .ksh exist)"
    assert_rc 1 'optionuse no_such_option_xyz'
}
