# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# lib/json/_store (see the default file for the functions).  zsh: a whole document is one data.map,
# DOC__js, with these keys:
#   ID#      the number of keys of object ID, or the length of array ID
#   ID:I     the key at position I of object ID
#   ID.KEY   the value of KEY in object ID
#   ID[I     element I of array ID
# zsh slows every function call down with the number of variables in the shell (an empty function
# took 8 us with a few hundred, 34 us with 10000 arrays), so one variable per container, as in the
# default, made a 140 KB document 3 times slower to write than in bash.  zsh's own associative
# arrays stay as fast with thousands of keys (18 us a data.map.get at 3000).  DOC__js is always a map
# lib/json made, so reads and writes use data.map.get_fast and set_fast.

shlibs.import data.map.global
shlibs.import data.map.clear
shlibs.import data.map.get_fast
shlibs.import data.map.set_fast
shlibs.import data.map.delete
shlibs.import data.map.undeclare
shlibs.import data.map.has
shlibs.import data.array.fill

__json_s_init() { data.map.global "${1}__js" 2>/dev/null || data.map.clear "${1}__js"; }
__json_s_drop() { data.map.undeclare "${1}__js"; }

__json_s_alloc() { data.map.set_fast "${1}__js" "${2}#" 0; }

__json_s_dealloc() {
    local __jsd_n __jsd_i=0 __jsd_k
    data.map.get_fast "${1}__js" "${2}#" __jsd_n
    while (( __jsd_i < __jsd_n )); do
        if [[ $3 = o ]]; then
            data.map.get_fast "${1}__js" "${2}:$__jsd_i" __jsd_k
            data.map.delete "${1}__js" "${2}.$__jsd_k"
            data.map.delete "${1}__js" "${2}:$__jsd_i"
        else
            data.map.delete "${1}__js" "${2}[$__jsd_i"
        fi
        __jsd_i=$(( __jsd_i + 1 ))
    done
    data.map.delete "${1}__js" "${2}#"
}

__json_s_exists() { data.map.has "${1}__js" "${2}#"; }

__json_s_mget() { data.map.get_fast "${1}__js" "${2}.$3" "$4"; }

__json_s_mset() {
    local __jss_n
    if [[ $5 = 1 ]]; then
        data.map.get_fast "${1}__js" "${2}#" __jss_n
        data.map.set_fast "${1}__js" "${2}:$__jss_n" "$3"
        data.map.set_fast "${1}__js" "${2}#" $(( __jss_n + 1 ))
    fi
    data.map.set_fast "${1}__js" "${2}.$3" "$4"
}

__json_s_mdel() {
    local __jsm_n __jsm_i=0 __jsm_t
    data.map.delete "${1}__js" "${2}.$3"
    data.map.get_fast "${1}__js" "${2}#" __jsm_n
    while (( __jsm_i < __jsm_n )); do
        data.map.get_fast "${1}__js" "${2}:$__jsm_i" __jsm_t
        [[ $__jsm_t != "$3" ]] || break
        __jsm_i=$(( __jsm_i + 1 ))
    done
    __json_s_shift "$1" "${2}:" "$__jsm_i" "$__jsm_n" "$2"
}

__json_s_klen() { data.map.get_fast "${1}__js" "${2}#" "$3"; }
__json_s_kget() { data.map.get_fast "${1}__js" "${2}:$3" "$4"; }

__json_s_keys() {
    local __jsk_d=$1 __jsk_id=$2 __jsk_a=$3 __jsk_n __jsk_i=0 __jsk_t
    data.map.get_fast "${__jsk_d}__js" "${__jsk_id}#" __jsk_n
    set --
    while (( __jsk_i < __jsk_n )); do
        data.map.get_fast "${__jsk_d}__js" "${__jsk_id}:$__jsk_i" __jsk_t
        set -- "$@" "$__jsk_t"
        __jsk_i=$(( __jsk_i + 1 ))
    done
    data.array.fill "$__jsk_a" "$@"
}

__json_s_alen() { data.map.get_fast "${1}__js" "${2}#" "$3"; }
__json_s_aget() { data.map.get_fast "${1}__js" "${2}[$3" "$4"; }

__json_s_aset() {
    local __jsa_n
    data.map.get_fast "${1}__js" "${2}#" __jsa_n
    (( $3 < __jsa_n )) || data.map.set_fast "${1}__js" "${2}#" $(( $3 + 1 ))
    data.map.set_fast "${1}__js" "${2}[$3" "$4"
}

__json_s_apush() {
    local __jsp_n
    data.map.get_fast "${1}__js" "${2}#" __jsp_n
    data.map.set_fast "${1}__js" "${2}[$__jsp_n" "$3"
    data.map.set_fast "${1}__js" "${2}#" $(( __jsp_n + 1 ))
}

__json_s_adel() {
    local __jsa_n
    data.map.get_fast "${1}__js" "${2}#" __jsa_n
    __json_s_shift "$1" "${2}[" "$3" "$__jsa_n" "$2"
}

# __json_s_shift DOC PREFIX I N ID   remove entry I of the N entries PREFIX0 .. PREFIX<N-1> of the
# document's map, moving the later ones down, and count ID's entries one less.
__json_s_shift() {
    local __jsh_i=$3 __jsh_t
    (( __jsh_i < $4 )) || return 0
    while (( __jsh_i + 1 < $4 )); do
        data.map.get_fast "${1}__js" "$2$(( __jsh_i + 1 ))" __jsh_t
        data.map.set_fast "${1}__js" "$2$__jsh_i" "$__jsh_t"
        __jsh_i=$(( __jsh_i + 1 ))
    done
    data.map.delete "${1}__js" "$2$(( $4 - 1 ))"
    data.map.set_fast "${1}__js" "${5}#" $(( $4 - 1 ))
}
