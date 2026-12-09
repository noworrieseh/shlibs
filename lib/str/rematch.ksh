# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See rematch.  ksh93: [[ =~ ]] with no process; .sh.match holds the match and the groups, but a group
# that did not take part at the end of the regex is left out altogether (`(a)(b)?(c)?` on "ab" has no
# index 3), so the groups are counted in the regex: each ( that is not escaped with \, not inside a
# bracket expression, and not a (? extension.  A regex that does not compile also gives 1, silently:
# str.regex tells the two apart (through regex.match, once per regex).  .sh.match is copied index by
# index first ("${.sh.match[@]}" would close up the gap a group in the middle leaves) into the scratch
# array __str_rematch_m, which is unset again before returning: an emulated local holds a scalar only.
shlibs.import str.regex data.array.clear data.array.append

__str_rematch() {
    data.array.isarray "$3" || return 2
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    local __str_rematch_x __str_rematch_r=$2 __str_rematch_c __str_rematch_n=0 __str_rematch_b=0 __str_rematch_i=0
    if ! [[ $1 =~ $2 ]]; then
        str.regex "$1" "$2" __str_rematch_x
        return
    fi
    unset __str_rematch_m
    for __str_rematch_c in "${!.sh.match[@]}"; do
        __str_rematch_m[__str_rematch_c]=${.sh.match[__str_rematch_c]}
    done
    # groups: count the ( that open one
    while [[ -n $__str_rematch_r ]]; do
        __str_rematch_c=${__str_rematch_r:0:1} __str_rematch_r=${__str_rematch_r:1}
        if (( __str_rematch_b )); then
            [[ $__str_rematch_c == ']' ]] && __str_rematch_b=0
            continue
        fi
        case $__str_rematch_c in
            \\) __str_rematch_r=${__str_rematch_r:1} ;;
            '[') __str_rematch_b=1
                 # a ] first in the expression (or after ^) is a member, not its end
                 [[ $__str_rematch_r == ?(^)']'* ]] && __str_rematch_r=${__str_rematch_r#?(^)']'} ;;
            '(') [[ $__str_rematch_r == '?'* ]] || (( __str_rematch_n++ )) ;;
        esac
    done
    data.array.clear "$3"
    while (( __str_rematch_i <= __str_rematch_n )); do
        data.array.append "$3" "${__str_rematch_m[__str_rematch_i]-}"
        (( __str_rematch_i++ ))
    done
    unset __str_rematch_m
}
