# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.optionuse shlibs.optiondone

# shlibs.optionuse is the old name of shlibs.optionenable (lib/shlibs/optionuse); the behaviour is
# tested in optionenable.test.sh.

test_is_optionenable() {
    set +o noglob
    shlibs.optionuse noglob
    case $TEST_SHELL in
        zsh) [[ -o noglob ]] || fail "noglob should be on" ;;
        *) case $- in *f*) ;; *) fail "noglob should be on" ;; esac ;;
    esac
    shlibs.optiondone
    set +o noglob
}

test_perf() {
    # 60-240 us
    assert_perf 1000 500 'shlibs.optionuse noglob; shlibs.optiondone' 'optionuse + optiondone'
}
