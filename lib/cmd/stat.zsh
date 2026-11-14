
# cmd.stat for zsh: see the default (same fields and results).  The zstat builtin (zsh/stat) reads
# the fields with no process; -L describes a symlink itself, as stat(1) does.
zmodload -F zsh/stat b:zstat 2>/dev/null

__cmd_stat() {
    emulate -L zsh
    local __cst_field=size __cst_var= __cst_opt
    local -a __cst_val
    local OPTIND=1
    while getopts ":f:v:" __cst_opt; do
        case $__cst_opt in
            f) __cst_field=$OPTARG ;;
            v) __cst_var=$OPTARG ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))
    [[ -z "$__cst_var" ]] || shlibs.isvarname "$__cst_var" || return 2
    [[ -n "$1" ]] && [[ -e "$1" || -L "$1" ]] || return 1
    case $__cst_field in
        size|mtime|atime|ctime|mode|uid|gid|nlink) ;;
        *) return 2 ;;
    esac
    zstat -L -A __cst_val "+$__cst_field" -- "$1" 2>/dev/null || return 1
    if [[ "$__cst_field" == mode ]]; then
        __shlibs_retvar "$__cst_var" "$(( [##8] __cst_val[1] & 8#7777 ))"
    else
        __shlibs_retvar "$__cst_var" "$__cst_val[1]"
    fi
}
