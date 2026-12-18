# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.option.names
# import: data.array.global
# import: data.array.join
# import: data.array.append

test_lists_options_this_shell_has() {
    data.array.global N
    shell.option.names N
    data.array.join N ' ' all
    case $TEST_SHELL in
        zsh)
            case " $all " in *' extendedglob '*) ;; *) fail "extendedglob missing" ;; esac
            ;;
        ksh)
            case " $all " in *' glob '*) ;; *) fail "glob missing" ;; esac
            case " $all " in *' pipefail '*) ;; *) fail "pipefail missing" ;; esac
            ;;
        dash)
            case " $all " in *' noglob '*) ;; *) fail "noglob missing" ;; esac
            ;;
        *)
            case " $all " in *' extglob '*) ;; *) fail "extglob missing" ;; esac
            case " $all " in *' noglob '*) ;; *) fail "noglob missing" ;; esac
            ;;
    esac
}

test_replaces_the_arrays_old_contents() {
    data.array.global N
    data.array.append N not-an-option
    shell.option.names N
    data.array.join N ' ' all
    case " $all " in *' not-an-option '*) fail "old element kept" ;; esac
}

test_bad_array_name() {
    assert_rc 2 "shell.option.names 'bad name'"
    assert_rc 2 "shell.option.names no_such_array_xyz"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global N
    case $TEST_SHELL in
        zsh) _b=1000 ;;
        dash|ksh) _b=5000 ;;
        *) _b=10000 ;;
    esac
    assert_perf "$_b" 20 'shell.option.names N'
}
