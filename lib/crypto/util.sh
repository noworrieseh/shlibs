# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.global

# crypto.util: internal helpers.  util.zsh has the zsh ones (__crypto_zchunk and the porter of the
# .bash files); this default has none of those, so crypto.util itself reports status 2 here.  What it
# does have is the bridge shared by the defaults of crypto.sig and crypto.x509.  In sh the
# byte arrays are data.array.* proxies throughout, so the bridge is a copy helper and a name for the
# data.bytes calls, not a conversion to native arrays.

shlibs.import data.array.fill data.bytes.fromhex data.bytes.tohex data.bytes.eq

__crypto_util() { return 2; }

# The POSIX crypto code (the defaults of asn1, sig and x509, and this file) reads a data.array.* array
# directly: __crypto_na_len NAME OUT gives its length (empty when NAME is not an array), and eval'd text
# names element I as ${NAME$__CRYPTO_AE$I$__CRYPTO_AZ}, dash's proxy scalar NAME__a_I.  ksh93's
# data.array is native (util.ksh: NAME[I]).
__CRYPTO_AE=__a_ __CRYPTO_AZ=
__crypto_na_len() {
  eval "$2=\${${1}__a_n:-}"
}

# __crypto_na_copy SRC DST   copy the byte array SRC into DST (which may be SRC).  Both are
# data.array.* proxy arrays in sh.  Status 0; 1 when SRC is absent; 2 for a bad name.
__crypto_na_copy() {
  local __cnc_src=$1 __cnc_dst=$2 __cnc_n __cnc_i=0 __cnc_v __cnc_list=
  shlibs.isvarname "$__cnc_src" "$__cnc_dst" || return 2
  __crypto_na_len "$__cnc_src" __cnc_n
  [ -n "$__cnc_n" ] || return 1
  while [ "$__cnc_i" -lt "$__cnc_n" ]; do
    eval "__cnc_v=\${$__cnc_src$__CRYPTO_AE$__cnc_i$__CRYPTO_AZ}"
    __cnc_list="${__cnc_list:+$__cnc_list }$__cnc_v"
    __cnc_i=$((__cnc_i + 1))
  done
  eval "set -- $__cnc_list"
  data.array.isarray "$__cnc_dst" || data.array.global "$__cnc_dst"   # an internal output: made here if new
  data.array.fill "$__cnc_dst" "$@"
}

# __crypto_na_sync NAME   the proxy is already the working form in sh, so this is a no-op.
__crypto_na_sync() {
  shlibs.isvarname "$1" || return 2
  return 0
}

# __crypto_na_in SRC DST   a copy of SRC in DST.
__crypto_na_in() { __crypto_na_copy "$1" "$2"; }

# __crypto_na_out SRC DST   a copy of SRC in DST, readable as a proxy (there are no native arrays).
__crypto_na_out() { __crypto_na_copy "$1" "$2"; }

# __crypto_na_fromhex HEX NAME   data.bytes.fromhex into NAME.
__crypto_na_fromhex() { data.bytes.fromhex "$1" "$2"; }

# __crypto_na_tohex NAME OUTVAR   the byte array NAME as hex.
__crypto_na_tohex() { data.bytes.tohex "$1" "$2"; }

# __crypto_na_eq A B   status 0 for equal byte arrays (not constant time: the callers compare public
# values such as hashes of signed data).
__crypto_na_eq() { data.bytes.eq "$1" "$2"; }
