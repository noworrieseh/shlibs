# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import cmd._helpers shell.retvar

# See wc.  bash: the input is read in pieces split at NUL bytes (read -r -d '', normally the whole
# file at once), in the C locale.  Bytes are their lengths plus one per NUL; newlines are counted by
# deleting everything else; words by joining the pieces with a letter where the NULs were (a NUL is
# part of a word) and letting word splitting count them, with globbing off.  wc.zsh runs this with
# shwordsplit, which zsh needs for the split.
__cmd_wc_count() {
    # __cmd_wc_count   count stdin into __cmd_wc_l __cmd_wc_w __cmd_wc_c
    local __cmd_wc_s __cmd_wc_p __cmd_wc_more=1 __cmd_wc_t= __cmd_wc_glob
    __cmd_wc_l=0 __cmd_wc_w=0 __cmd_wc_c=0
    while :; do
        IFS= read -r -d '' __cmd_wc_p || __cmd_wc_more=0
        __cmd_wc_c=$((__cmd_wc_c + ${#__cmd_wc_p} + __cmd_wc_more))
        __cmd_wc_s=${__cmd_wc_p//[!$'\n']/}
        __cmd_wc_l=$((__cmd_wc_l + ${#__cmd_wc_s}))
        if (( __cmd_wc_dow )); then
            __cmd_wc_t=$__cmd_wc_t$__cmd_wc_p
            # a NUL is a word character for BSD wc; GNU wc skips it (it is not printable)
            [[ $__cmd_wc_more -eq 0 || $__SHLIBS_CMD_FLAVOR == gnu ]] || __cmd_wc_t=${__cmd_wc_t}x
        fi
        [[ $__cmd_wc_more -eq 1 ]] || break
    done
    if (( __cmd_wc_dow )); then
        case $- in *f*) __cmd_wc_glob=0 ;; *) __cmd_wc_glob=1; set -f ;; esac
        # carriage return, vertical tab and form feed become spaces: zsh does not treat them as white
        # space in IFS, and would make empty fields between them
        __cmd_wc_t=${__cmd_wc_t//[$'\r\v\f']/ }
        local IFS=$' \t\n'
        set -- $__cmd_wc_t
        __cmd_wc_w=$#
        [[ $__cmd_wc_glob -eq 0 ]] || set +f
    fi
}

__cmd_wc() {
    __cmd_takevar "$@" || return 2
    shift "$__cmd_shift"
    __cmd_flavor   # the counting below depends on it
    local __cmd_wc_v=$__cmd_var __cmd_wc_a __cmd_wc_f __cmd_wc_line __cmd_wc_out= __cmd_wc_nums __cmd_wc_lc=${LC_ALL-} LC_ALL=C
    local -i __cmd_wc_dol=0 __cmd_wc_dow=0 __cmd_wc_doc=0 __cmd_wc_k=0 __cmd_wc_rc=0 __cmd_wc_width=1 \
             __cmd_wc_tl=0 __cmd_wc_tw=0 __cmd_wc_tc=0 __cmd_wc_nfiles __cmd_wc_min=1 __cmd_wc_sel
    local __cmd_wc_l __cmd_wc_w __cmd_wc_c
    local -a __cmd_wc_rows=()
    for __cmd_wc_a in "$@"; do
        case $__cmd_wc_a in
            --) ((__cmd_wc_k++)); break ;;
            ""|-|[!-]*) break ;;
            -*[!clw]*) __cmd_unsupported wc "$__cmd_wc_a"; LC_ALL=$__cmd_wc_lc; return 2 ;;
            -*) [[ $__cmd_wc_a == *l* ]] && __cmd_wc_dol=1
                [[ $__cmd_wc_a == *w* ]] && __cmd_wc_dow=1
                [[ $__cmd_wc_a == *c* ]] && __cmd_wc_doc=1
                ((__cmd_wc_k++)) ;;
        esac
    done
    shift "$__cmd_wc_k"
    (( __cmd_wc_dol || __cmd_wc_dow || __cmd_wc_doc )) || { __cmd_wc_dol=1 __cmd_wc_dow=1 __cmd_wc_doc=1; }
    __cmd_wc_sel=$(( __cmd_wc_dol + __cmd_wc_dow + __cmd_wc_doc ))
    __cmd_wc_nfiles=$#
    local __cmd_wc_stdin=0
    (( $# > 0 )) || { set -- -; __cmd_wc_stdin=1; }

    # count every input first: GNU's column width depends on all of them
    for __cmd_wc_f in "$@"; do
        if [[ $__cmd_wc_f == - ]]; then
            __cmd_wc_count
            # GNU sizes the columns from the file when stdin is a regular file (wc <FILE), like a FILE
            # argument, and uses at least 7 for a pipe or a terminal
            [[ -f /dev/stdin ]] || __cmd_wc_min=7
        elif [[ -r $__cmd_wc_f && ! -d $__cmd_wc_f ]]; then
            __cmd_wc_count <"$__cmd_wc_f"
            [[ -f $__cmd_wc_f ]] || __cmd_wc_min=7
        else
            if [[ -d $__cmd_wc_f ]]; then
                printf 'cmd.wc: %s: read: Is a directory\n' "$__cmd_wc_f" >&2
            else
                printf 'cmd.wc: %s: open: No such file or directory\n' "$__cmd_wc_f" >&2
            fi
            __cmd_wc_rc=1
            continue
        fi
        __cmd_wc_tl+=__cmd_wc_l __cmd_wc_tw+=__cmd_wc_w __cmd_wc_tc+=__cmd_wc_c
        __cmd_wc_rows+=("$__cmd_wc_l $__cmd_wc_w $__cmd_wc_c $__cmd_wc_f")
    done

    # one input and --var: the counts alone
    if [[ -n $__cmd_wc_v && $__cmd_wc_nfiles -le 1 ]]; then
        __cmd_wc_nums=
        for __cmd_wc_line in "${__cmd_wc_rows[@]}"; do
            set -- ${__cmd_wc_line}
            (( __cmd_wc_dol )) && __cmd_wc_nums=$1
            (( __cmd_wc_dow )) && __cmd_wc_nums=${__cmd_wc_nums:+$__cmd_wc_nums }$2
            (( __cmd_wc_doc )) && __cmd_wc_nums=${__cmd_wc_nums:+$__cmd_wc_nums }$3
            break
        done
        LC_ALL=$__cmd_wc_lc
        shell.retvar "$__cmd_wc_v" "$__cmd_wc_nums" || return
        return $__cmd_wc_rc
    fi

    __cmd_flavor
    if [[ $__SHLIBS_CMD_FLAVOR == gnu ]]; then
        if (( __cmd_wc_nfiles <= 1 && __cmd_wc_sel == 1 )); then
            __cmd_wc_width=1
        else
            local __cmd_wc_digits=$__cmd_wc_tc
            __cmd_wc_width=${#__cmd_wc_digits}
            (( __cmd_wc_width >= __cmd_wc_min )) || __cmd_wc_width=$__cmd_wc_min
        fi
    fi
    (( __cmd_wc_nfiles > 1 )) && __cmd_wc_rows+=("$__cmd_wc_tl $__cmd_wc_tw $__cmd_wc_tc total")
    for __cmd_wc_line in "${__cmd_wc_rows[@]}"; do
        __cmd_wc_l=${__cmd_wc_line%% *}; __cmd_wc_line=${__cmd_wc_line#* }
        __cmd_wc_w=${__cmd_wc_line%% *}; __cmd_wc_line=${__cmd_wc_line#* }
        __cmd_wc_c=${__cmd_wc_line%% *}; __cmd_wc_f=${__cmd_wc_line#* }
        __cmd_wc_a=
        if [[ $__SHLIBS_CMD_FLAVOR == bsd ]]; then
            (( __cmd_wc_dol )) && printf -v __cmd_wc_nums ' %7d' "$__cmd_wc_l" && __cmd_wc_a+=$__cmd_wc_nums
            (( __cmd_wc_dow )) && printf -v __cmd_wc_nums ' %7d' "$__cmd_wc_w" && __cmd_wc_a+=$__cmd_wc_nums
            (( __cmd_wc_doc )) && printf -v __cmd_wc_nums ' %7d' "$__cmd_wc_c" && __cmd_wc_a+=$__cmd_wc_nums
        else
            (( __cmd_wc_dol )) && printf -v __cmd_wc_nums ' %*d' "$__cmd_wc_width" "$__cmd_wc_l" && __cmd_wc_a+=$__cmd_wc_nums
            (( __cmd_wc_dow )) && printf -v __cmd_wc_nums ' %*d' "$__cmd_wc_width" "$__cmd_wc_w" && __cmd_wc_a+=$__cmd_wc_nums
            (( __cmd_wc_doc )) && printf -v __cmd_wc_nums ' %*d' "$__cmd_wc_width" "$__cmd_wc_c" && __cmd_wc_a+=$__cmd_wc_nums
            __cmd_wc_a=${__cmd_wc_a# }
        fi
        (( __cmd_wc_stdin )) || __cmd_wc_a+=" $__cmd_wc_f"
        __cmd_wc_out+=$__cmd_wc_a$'\n'
    done
    LC_ALL=$__cmd_wc_lc
    if [[ -n $__cmd_wc_v ]]; then
        shell.retvar "$__cmd_wc_v" "$__cmd_wc_out" raw || return
    else
        printf '%s' "$__cmd_wc_out"
    fi
    return $__cmd_wc_rc
}
