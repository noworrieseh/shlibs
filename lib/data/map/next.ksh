# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap data.map.iterfree

# See next.  ksh93: as next.bash, with evals where bash has namerefs and printf -v.  data.map.each calls
# FUNC between two calls, and FUNC may walk another map: nothing is kept outside the cursor itself.
__data_map_next() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    eval "__dmn_c=\${$1-}"
    [[ -n $__dmn_c ]] || return 2
    __dmn_m=${__dmn_c%% *} __dmn_s=${__dmn_c#* }
    __dmn_i=${__dmn_s%% *} __dmn_n=${__dmn_s#* }
    while (( __dmn_i < __dmn_n )); do
        eval "[[ -n \${${1}__keys[__dmn_i]+x} ]]" || return 2
        eval "__dmn_k=\${${1}__keys[__dmn_i]}"
        (( __dmn_i++ ))
        if ! eval "[[ -n \${$__dmn_m[\$__dmn_k]+x} ]]"; then
            data.map.ismap "$__dmn_m" || return 2      # the map is gone
            continue                                    # deleted since data.map.iter
        fi
        eval "$1=\"\$__dmn_m \$__dmn_i \$__dmn_n\"; $2=\$__dmn_k; $3=\${$__dmn_m[\$__dmn_k]}"
        return 0
    done
    data.map.iterfree "$1"
    return 1
}
