shlibs.import data.array.isarray

# See final.  sh: the carry is padded in a data.array.* proxy: 0x80, zeros to 56 bytes in the last
# block, then the bit length as eight little-endian bytes.  _blocks.sh's expression runs on the last
# one or two blocks.
shlibs.import crypto.hash.md5._blocks crypto.hash.md5._state data.bytes.valid data.bytes.fromwords
shlibs.import data.array.local data.array.fill data.array.append data.array.length

__crypto_hash_md5_final() {
    data.array.local __crypto_hash_md5_final_m
    data.array.isarray "$2" || return 2
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    local IFS=' 	
' _s_st=$1 _s_out=$2 _s_t _s_in _s_total _s_bits _s_n _s_z _s_i _s_v _s_zeros
    local _H0 _H1 _H2 _H3 _a _b _c _d _t \
          _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
    eval "_s_t=\${$1-}"
    __crypto_hash_md5_state "$_s_t" || return 2
    set -- $_s_t
    [ $# -ge 5 ] && [ $# -le 68 ] || return 2
    _H0=$1 _H1=$2 _H2=$3 _H3=$4 _s_total=$5
    shift 5
    [ $# -eq $((_s_total % 64)) ] || return 2
    data.array.fill __crypto_hash_md5_final_m "$@" || return 2
    data.array.append __crypto_hash_md5_final_m 128 || return 2
    data.array.length __crypto_hash_md5_final_m _s_n || return 2
    _s_z=$(( (56 - _s_n % 64 + 64) % 64 ))
    if [ $_s_z -gt 0 ]; then
        _s_zeros=
        while [ $_s_z -gt 0 ]; do
            _s_zeros="${_s_zeros} 0"
            _s_z=$((_s_z - 1))
        done
        data.array.append __crypto_hash_md5_final_m ${_s_zeros# } || return 2
    fi
    _s_bits=$((_s_total * 8))
    _s_i=0
    while [ $_s_i -lt 8 ]; do
        _s_v=$(( (_s_bits >> (8 * _s_i)) & 255 ))
        data.array.append __crypto_hash_md5_final_m "$_s_v" || return 2
        _s_i=$((_s_i + 1))
    done
    data.bytes.valid __crypto_hash_md5_final_m _s_in || return 2
    eval "set -- $_s_in"
    while [ $# -ge 64 ]; do
        eval "$__CRYPTO_HASH_MD5_BLOCK"
        shift 64
    done
    data.bytes.fromwords 4 "$_s_out" le "$_H0" "$_H1" "$_H2" "$_H3" || return 2
    eval "$_s_st="
}
