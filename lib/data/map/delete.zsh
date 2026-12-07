# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import data.map.ismap
__data_map_delete() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # data.map.readonly
    case $2 in
        *\[*|*\]*)
            # zsh before 5.9 stops with "invalid parameter name" on unset "NAME[KEY]" when KEY has an
            # unbalanced [ or ] (and that error ends the calling function): rebuild the map without KEY.
            if [[ $ZSH_VERSION == ([0-4]|5.[0-8])(|.*) ]]; then
                local -a __dmd_kv __dmd_new
                local -i __dmd_i
                eval "__dmd_kv=(\"\${(@kv)${1}}\")"
                for (( __dmd_i = 1; __dmd_i < ${#__dmd_kv}; __dmd_i += 2 )); do
                    [[ ${__dmd_kv[__dmd_i]} == "$2" ]] || __dmd_new+=("${__dmd_kv[__dmd_i]}" "${__dmd_kv[__dmd_i+1]}")
                done
                eval "${1}=(\"\${__dmd_new[@]}\")"
                return 0
            fi
            ;;
    esac
    unset "${1}[${2}]"
}
