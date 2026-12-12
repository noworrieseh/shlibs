# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.path.normpath for zsh: see the default file (same results).  The components are split into an
# array with ${(s:/:)} and kept on a stack, about twice as fast in zsh as the string loop.  Locals
# are named __pnz_ so that they do not hide an OUTVAR named like the default's temporaries.
__fs_path_normpath() {
    emulate -L zsh
    [[ -n "$1" ]] || return 1
    [[ -z "$2" ]] || shlibs.isvarname "$2" || return 2
    local __pnz_c __pnz_r
    local -a __pnz_s
    for __pnz_c in "${(@s:/:)1}"; do
        case $__pnz_c in
            ''|.) ;;
            ..)
                if (( ${#__pnz_s} )) && [[ "${__pnz_s[-1]}" != .. ]]; then
                    __pnz_s[-1]=()
                elif [[ "$1" != /* ]]; then
                    __pnz_s+=(..)
                fi ;;
            *)  __pnz_s+=("$__pnz_c") ;;
        esac
    done
    __pnz_r=${(j:/:)__pnz_s}
    [[ "$1" == /* ]] && __pnz_r=/$__pnz_r
    shell.retvar "$2" "${__pnz_r:-.}"
}
