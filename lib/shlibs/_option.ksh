
# __shlibs_option_push ON OPT... (see _option).  ksh (not supported yet: untested): set -o names, read
# from `set -o`; the stack is the array __SHLIBS_OPT_STACK.
__shlibs_option_push() {
    [[ -z "${__SHLIBS_OPT_STACK+x}" ]] && set -A __SHLIBS_OPT_STACK

    typeset __sop_on=$1 __sop_opt __sop_saved=""
    shift
    for __sop_opt in "$@"; do
        case "$(set -o)" in
            *"$__sop_opt"*" on"*)  __sop_saved="${__sop_saved}set -o $__sop_opt;" ;;
            *"$__sop_opt"*" off"*) __sop_saved="${__sop_saved}set +o $__sop_opt;" ;;
            *)                     eval "$__sop_saved"; return 1 ;;
        esac
        if [[ $__sop_on == 1 ]]; then
            set -o "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
        else
            set +o "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
        fi
    done

    __SHLIBS_OPT_STACK[${#__SHLIBS_OPT_STACK[@]}]="$__sop_saved"
}
