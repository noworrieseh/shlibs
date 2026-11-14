
# See wc.  bash: the input is read in pieces split at NUL bytes (read -r -d '', normally the whole
# file at once), in the C locale.  -c adds up their lengths and one per NUL; -l counts newlines by
# deleting everything else; -w joins the pieces with a letter where the NULs were (a NUL is part
# of a word) and lets word splitting count the words, with globbing off.  wc.zsh runs this with
# shwordsplit, which zsh needs for the split.
__cmd_wc_count() {
    # __cmd_wc_count MODE   count stdin into __cmd_wc_n
    local __cmd_wc_c __cmd_wc_s __cmd_wc_more=1 __cmd_wc_t= __cmd_wc_glob
    __cmd_wc_n=0
    while :; do
        IFS= read -r -d '' __cmd_wc_c || __cmd_wc_more=0
        case $1 in
            c) __cmd_wc_n=$((__cmd_wc_n + ${#__cmd_wc_c} + __cmd_wc_more)) ;;
            l)
                __cmd_wc_s=${__cmd_wc_c//[!$'\n']/}
                __cmd_wc_n=$((__cmd_wc_n + ${#__cmd_wc_s}))
                ;;
            w)
                __cmd_wc_t=$__cmd_wc_t$__cmd_wc_c
                [[ $__cmd_wc_more -eq 0 ]] || __cmd_wc_t=${__cmd_wc_t}x
                ;;
        esac
        [[ $__cmd_wc_more -eq 1 ]] || break
    done
    if [[ $1 == w ]]; then
        case $- in *f*) __cmd_wc_glob=0 ;; *) __cmd_wc_glob=1; set -f ;; esac
        # carriage return, vertical tab and form feed become spaces: zsh does not treat them as white
        # space in IFS, and would make empty fields between them
        __cmd_wc_t=${__cmd_wc_t//[$'\r\v\f']/ }
        local IFS=$' \t\n'
        set -- $__cmd_wc_t
        __cmd_wc_n=$#
        [[ $__cmd_wc_glob -eq 0 ]] || set +f
    fi
}

__cmd_wc() {
    local OPTIND=1 __cmd_wc_opt __cmd_wc_mode= __cmd_wc_var= __cmd_wc_n LC_ALL=C
    while getopts ":clwv:" __cmd_wc_opt; do
        case $__cmd_wc_opt in
            c|l|w)
                [[ -z $__cmd_wc_mode ]] || return 2
                __cmd_wc_mode=$__cmd_wc_opt
                ;;
            v) __cmd_wc_var=$OPTARG ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))
    [[ -n $__cmd_wc_mode && $# -le 1 ]] || return 2
    if [[ -n $__cmd_wc_var ]]; then
        shlibs.isvarname "$__cmd_wc_var" || return 2
    fi
    if [[ $# -eq 0 || $1 == - ]]; then
        __cmd_wc_count "$__cmd_wc_mode"
    else
        [[ -r $1 && ! -d $1 ]] || return 1
        __cmd_wc_count "$__cmd_wc_mode" <"$1"
    fi
    __shlibs_retvar "$__cmd_wc_var" "$__cmd_wc_n"
}
