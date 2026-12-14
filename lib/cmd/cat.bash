# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import cmd._helpers shell.retvar

# See cat.  bash and zsh: read -r -d '' splits the input at NUL bytes, and each part is written back
# with the NUL that ended it; the last part has none.  The C locale keeps read from treating the
# bytes as characters.  -n, -b and -s read lines instead (a line holding a NUL is cut there), and
# number lines ("%6d\t") as this system's cat does: each FILE from 1 on macOS and the BSDs, across
# all the FILEs on GNU systems.  Any other option gives status 2.
__cmd_cat_one() {
    local __cmd_cat_c
    while IFS= read -r -d '' __cmd_cat_c; do
        if [[ -n $__cmd_cat_v ]]; then
            __cmd_cat_acc+=$__cmd_cat_c
        else
            printf '%s\0' "$__cmd_cat_c" || return 1
        fi
    done
    __cmd_cat_put "$__cmd_cat_c"
}

# line mode for -n, -b and -s; __cmd_cat_no is the line number, kept across files
__cmd_cat_lines() {
    local __cmd_cat_l __cmd_cat_e __cmd_cat_nl
    while :; do
        # a last line without a newline is kept as it is
        if IFS= read -r __cmd_cat_l; then __cmd_cat_nl=$'\n'
        elif [[ -n $__cmd_cat_l ]]; then __cmd_cat_nl=
        else break
        fi
        if [[ -z $__cmd_cat_l ]]; then
            if (( __cmd_cat_s && __cmd_cat_blank )); then continue; fi
            __cmd_cat_blank=1
        else
            __cmd_cat_blank=0
        fi
        if (( __cmd_cat_b )) && [[ -z $__cmd_cat_l ]]; then
            __cmd_cat_e=
        elif (( __cmd_cat_n || __cmd_cat_b )); then
            ((__cmd_cat_no++))
            printf -v __cmd_cat_e '%6d\t' "$__cmd_cat_no"
        else
            __cmd_cat_e=
        fi
        __cmd_cat_put "$__cmd_cat_e$__cmd_cat_l$__cmd_cat_nl" || return 1
    done
}

# output goes to stdout, or is collected for --var (NUL bytes cannot be kept there)
__cmd_cat_put() {
    if [[ -n $__cmd_cat_v ]]; then
        __cmd_cat_acc+=$1
    else
        printf '%s' "$1"
    fi
}

__cmd_cat() {
    __cmd_takevar "$@" || return 2
    shift "$__cmd_shift"
    local __cmd_cat_lc=${LC_ALL-} LC_ALL=C __cmd_cat_v=$__cmd_var __cmd_cat_acc= __cmd_cat_f __cmd_cat_rc=0 __cmd_cat_a
    local -i __cmd_cat_n=0 __cmd_cat_b=0 __cmd_cat_s=0 __cmd_cat_no=0 __cmd_cat_blank=0 __cmd_cat_k=0
    # options before the FILEs; one this code does not do runs the system cat
    for __cmd_cat_a in "$@"; do
        case $__cmd_cat_a in
            --) ((__cmd_cat_k++)); break ;;
            ""|-|[!-]*) break ;;
            -*[!nbsu]*) __cmd_unsupported cat "$__cmd_cat_a"; LC_ALL=$__cmd_cat_lc; return 2 ;;
            -*) [[ $__cmd_cat_a == *n* ]] && __cmd_cat_n=1
                [[ $__cmd_cat_a == *b* ]] && __cmd_cat_b=1
                [[ $__cmd_cat_a == *s* ]] && __cmd_cat_s=1
                ((__cmd_cat_k++)) ;;
        esac
    done
    shift "$__cmd_cat_k"
    [[ $# -gt 0 ]] || set -- -
    __cmd_flavor
    for __cmd_cat_f in "$@"; do
        # BSD cat numbers (and squeezes) each FILE on its own; GNU cat counts across them
        [[ $__SHLIBS_CMD_FLAVOR == bsd ]] && __cmd_cat_no=0 __cmd_cat_blank=0
        if [[ $__cmd_cat_f == - ]]; then
            if (( __cmd_cat_n || __cmd_cat_b || __cmd_cat_s )); then __cmd_cat_lines; else __cmd_cat_one; fi || __cmd_cat_rc=1
        elif [[ -r $__cmd_cat_f && ! -d $__cmd_cat_f ]]; then
            if (( __cmd_cat_n || __cmd_cat_b || __cmd_cat_s )); then
                __cmd_cat_lines <"$__cmd_cat_f"
            else
                __cmd_cat_one <"$__cmd_cat_f"
            fi || __cmd_cat_rc=1
        else
            if [[ -d $__cmd_cat_f ]]; then
                printf 'cmd.cat: %s: Is a directory\n' "$__cmd_cat_f" >&2
            else
                printf 'cmd.cat: %s: No such file or directory\n' "$__cmd_cat_f" >&2
            fi
            __cmd_cat_rc=1
        fi
    done
    [[ -z $__cmd_cat_v ]] || shell.retvar "$__cmd_cat_v" "$__cmd_cat_acc" raw
    LC_ALL=$__cmd_cat_lc
    return $__cmd_cat_rc
}
