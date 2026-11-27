shlibs.import data.array.isarray

# See update.  sh: the carry and the new bytes become the positional parameters (data.bytes.valid,
# one call), _blocks.sh's block expression runs on each 64 of them, and what is left is the new carry.
shlibs.import crypto.hash.sha256._blocks crypto.hash.sha256._state data.bytes.valid

__crypto_hash_sha256_update() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    data.array.isarray "$2" || return 2
    local IFS=' 	
' _s_st=$1 _s_t _s_in _s_total _s_k
    local _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7 _a _b _c _d _e _f _g _h _t _X _Y \
          _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
    eval "_s_t=\${$1-}"
    __crypto_hash_sha256_state "$_s_t" || return 2
    data.bytes.valid "$2" _s_in || return 2
    set -- $_s_t
    [ $# -ge 9 ] && [ $# -le 72 ] || return 2
    _H0=$1 _H1=$2 _H2=$3 _H3=$4 _H4=$5 _H5=$6 _H6=$7 _H7=$8 _s_total=$9
    shift 9
    [ $# -eq $((_s_total % 64)) ] || return 2
    _s_k=$#
    eval "set -- \"\$@\" $_s_in"
    _s_total=$((_s_total + $# - _s_k))
    while [ $# -ge 64 ]; do
        eval "$__CRYPTO_HASH_SHA256_BLOCK"
        shift 64
    done
    _s_t="$_H0 $_H1 $_H2 $_H3 $_H4 $_H5 $_H6 $_H7 $_s_total"
    [ $# -eq 0 ] || _s_t="$_s_t $*"
    eval "$_s_st=\$_s_t"
}

