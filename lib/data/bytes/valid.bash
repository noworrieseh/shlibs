# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See valid.  bash (3.2 to 5.x): the elements joined by the shell in one expansion ("${A[*]}" with
# IFS=|), not data.array.join's loop, and no copy of the array:
# - one case: only digits and |, no empty element, no leading zero, no number of four digits;
# - one arithmetic command: the elements or-ed together are below 256, so every one is (the case
#   has left nothing but numbers in the expression);
# - an element holding a | would pass both as two numbers: a second join, with spaces, must have
#   no |.
# A 16 KB array takes about 6 ms (data.array.join's loop alone takes longer).
shlibs.import data.array.isarray

__data_bytes_valid() {
    data.array.isarray "$1" || return 2
    local IFS='|' __dbv_l
    local -i __dbv_n
    eval "__dbv_n=\${#$1[@]} __dbv_l=\"\${$1[*]}\""
    if (( __dbv_n )); then
        case "|$__dbv_l|" in
            *[!0123456789\|]*|*'||'*|*'|'0[0-9]*|*[0-9][0-9][0-9][0-9]*) return 1 ;;
        esac
        (( (0|$__dbv_l) < 256 )) || return 1
        IFS=' '
        eval "__dbv_l=\"\${$1[*]}\""
        [[ $__dbv_l != *'|'* ]] || return 1
    fi
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        [[ $IFS == ' ' ]] || __dbv_l=
        printf -v "$2" '%s' "$__dbv_l"
    fi
}
