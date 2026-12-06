# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import data.array.clear data.array.local
shlibs.import data.array.append

# fs.file.list for zsh: see the default (same options and results).  Glob qualifiers do the work: N for
# no match, D for dot names, `.` `/` `@` for the types (they look at the entry itself, so a symlink is
# only `@`), and :t for the names.  Qualifiers cannot come from a variable, so each type has its glob.
__fs_file_list() {
    emulate -L zsh
    local __fls_a= __fls_t=
    while :; do
        case $1 in
            -a) __fls_a=1; shift ;;
            -t) case $2 in f|d|l) __fls_t=$2 ;; *) return 2 ;; esac; shift 2 ;;
            --) shift; break ;;
            -?*) return 2 ;;
            *)  break ;;
        esac
    done
    data.array.isarray "$2" || return 2
    [[ -n "$1" && -d "$1" ]] || return 1
    local __fls_d=${1%/}
    data.array.local __fls_m
    case $__fls_t in
        f) __fls_m=( "$__fls_d"/*(DN.:t) ) ;;
        d) __fls_m=( "$__fls_d"/*(DN/:t) ) ;;
        l) __fls_m=( "$__fls_d"/*(DN@:t) ) ;;
        *) __fls_m=( "$__fls_d"/*(DN:t) ) ;;
    esac
    # dot names first, as in the default; without -a, none
    if [[ -n "$__fls_a" ]]; then
        __fls_m=( ${(M)__fls_m:#.*} ${__fls_m:#.*} )
    else
        __fls_m=( ${__fls_m:#.*} )
    fi
    data.array.clear "$2"
    (( ${#__fls_m} )) || return 0
    data.array.append "$2" "${__fls_m[@]}"
}
