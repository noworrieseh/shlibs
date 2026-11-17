# optionuse OPT...   enable shell options (shopt names or set -o names) and
# remember how to put each one back; optiondone restores the last group.
# No subshells: this runs on hot paths such as fs.path.trimslash.
__shlibs_optionuse() {
    declare -p __SHLIBS_OPT_STACK >/dev/null 2>&1 || __SHLIBS_OPT_STACK=()

    local __opt __saved=""
    for __opt in "$@"; do
        if shopt -q "$__opt" 2>/dev/null; then
            __saved+="shopt -s $__opt;"                 # shopt option, already on
        elif shopt -s "$__opt" 2>/dev/null; then
            __saved+="shopt -u $__opt;"                 # shopt option, was off, now on
        else
            # not a shopt option: try set -o
            if [[ -o "$__opt" ]]; then
                __saved+="set -o $__opt;"
            else
                __saved+="set +o $__opt;"
            fi
            if ! set -o "$__opt" 2>/dev/null; then
                eval "$__saved"                         # undo what was already changed
                return 1
            fi
        fi
    done

    __SHLIBS_OPT_STACK+=("$__saved")
}
