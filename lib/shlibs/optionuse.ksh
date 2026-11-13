
__shlibs_optionuse() {
    [[ -z "${__SHLIBS_OPT_STACK+x}" ]] && set -A __SHLIBS_OPT_STACK

    typeset __opt __saved=""
    for __opt in "$@"; do
        # Check current state of the option via set -o output
        case "$(set -o)" in
            *"$__opt"*" on"*)  __saved="${__saved}set -o $__opt;" ;;
            *"$__opt"*" off"*) __saved="${__saved}set +o $__opt;" ;;
            *)                 return 1 ;;
        esac

        set -o "$__opt" 2>/dev/null || return 1
    done

    __SHLIBS_OPT_STACK[${#__SHLIBS_OPT_STACK[@]}]="$__saved"
}

