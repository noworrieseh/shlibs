shlibs.import data.array.local data.array.global
shlibs.import data.array.isarray

# module state: data.array arrays made once, when the module is loaded (only data.array.global and
# data.array.local make arrays)
for __shlibs_arr in __CRYPTO_HASH_SHA384_SH_K __CRYPTO_HASH_SHA384_SH_IV; do
    data.array.isarray "$__shlibs_arr" || data.array.global "$__shlibs_arr"
done
unset __shlibs_arr
# See bytes for the contract.  sh (dash): pure POSIX shell, with the bytes in data.array proxy
# arrays and the compression state in local scalars.  Dash has no arrays, no comma operator in
# arithmetic and no arithmetic expression variables, so the round sequence cannot be one
# arithmetic expression as it is in the bash/zsh files.  Instead an init pass builds eight strings
# of plain POSIX assignment statements with literal 64-bit constants and fixed scalar names; each
# 128-byte block loads its bytes into _m0.._m127 and evals the eight strings.
# K and the IV are converted once at load time by m.fix.toword (dash saturates a bare literal
# above 2^63-1, so the library's conversion is needed for those constants).

shlibs.import crypto.hash.md_pad m.fix.toword shlibs.isvarname \
  data.array.clear data.array.get data.array.length data.array.map data.array.set \
  data.bytes.fromwords str.isdigit

# data.array.map calls FUNC VALUE OUTVAR; m.fix.toword takes the type first.  These are i64 words.
__crypto_hash_sha384_toword() { m.fix.toword i64 "0x$1" "$2"; }

# Round constants K[0..79], the same SHA-512 table as sha384.bash.
data.array.map __CRYPTO_HASH_SHA384_SH_K __crypto_hash_sha384_toword \
  428a2f98d728ae22 7137449123ef65cd b5c0fbcfec4d3b2f e9b5dba58189dbbc \
  3956c25bf348b538 59f111f1b605d019 923f82a4af194f9b ab1c5ed5da6d8118 \
  d807aa98a3030242 12835b0145706fbe 243185be4ee4b28c 550c7dc3d5ffb4e2 \
  72be5d74f27b896f 80deb1fe3b1696b1 9bdc06a725c71235 c19bf174cf692694 \
  e49b69c19ef14ad2 efbe4786384f25e3 0fc19dc68b8cd5b5 240ca1cc77ac9c65 \
  2de92c6f592b0275 4a7484aa6ea6e483 5cb0a9dcbd41fbd4 76f988da831153b5 \
  983e5152ee66dfab a831c66d2db43210 b00327c898fb213f bf597fc7beef0ee4 \
  c6e00bf33da88fc2 d5a79147930aa725 06ca6351e003826f 142929670a0e6e70 \
  27b70a8546d22ffc 2e1b21385c26c926 4d2c6dfc5ac42aed 53380d139d95b3df \
  650a73548baf63de 766a0abb3c77b2a8 81c2c92e47edaee6 92722c851482353b \
  a2bfe8a14cf10364 a81a664bbc423001 c24b8b70d0f89791 c76c51a30654be30 \
  d192e819d6ef5218 d69906245565a910 f40e35855771202a 106aa07032bbd1b8 \
  19a4c116b8d2d0c8 1e376c085141ab53 2748774cdf8eeb99 34b0bcb5e19b48a8 \
  391c0cb3c5c95a63 4ed8aa4ae3418acb 5b9cca4f7763e373 682e6ff3d6b2b8a3 \
  748f82ee5defb2fc 78a5636f43172f60 84c87814a1f0ab72 8cc702081a6439ec \
  90befffa23631e28 a4506cebde82bde9 bef9a3f7b2c67915 c67178f2e372532b \
  ca273eceea26619c d186b8c721c0c207 eada7dd6cde0eb1e f57d4f7fee6ed178 \
  06f067aa72176fba 0a637dc5a2c898a6 113f9804bef90dae 1b710b35131c471b \
  28db77f523047d84 32caab7b40c72493 3c9ebe0a15c9bebc 431d67c49c100d4c \
  4cc5d4becb3e42b6 597f299cfc657e2a 5fcb6fab3ad6faec 6c44198c4a475817
# Initial hash value H0..H7.
data.array.map __CRYPTO_HASH_SHA384_SH_IV __crypto_hash_sha384_toword \
  cbbb9d5dc1059ed8 629a292a367cd507 9159015a3070dd17 152fecd8f70e5939 \
  67332667ffc00b31 8eb44a8768581511 db0c2e0d64f98fa7 47b5481dbefa4fa4

__CRYPTO_HASH_SHA384_SH_BLOCK_0=
__CRYPTO_HASH_SHA384_SH_BLOCK_1=
__CRYPTO_HASH_SHA384_SH_BLOCK_2=
__CRYPTO_HASH_SHA384_SH_BLOCK_3=
__CRYPTO_HASH_SHA384_SH_BLOCK_4=
__CRYPTO_HASH_SHA384_SH_BLOCK_5=
__CRYPTO_HASH_SHA384_SH_BLOCK_6=
__CRYPTO_HASH_SHA384_SH_BLOCK_7=
__CRYPTO_HASH_SHA384_SH_M_LOCALS=

# Text of rotr(X,N) / shr(X,N).  Arithmetic is signed 64-bit, so every right shift is masked;
# C precedence does the grouping (>> and << bind tighter than &, which binds tighter than ^ |).
__crypto_hash_sha384_sh_rotr() { # X N OUT
  local __g_x=$1 __g_n=$2 __g_m=$((64 - $2))
  shlibs.retvar "$3" "($__g_x>>$__g_n&((1<<$__g_m)-1)|$__g_x<<$__g_m)"
}
__crypto_hash_sha384_sh_shr() { # X N OUT
  local __g_x=$1 __g_n=$2 __g_m=$((64 - $2))
  shlibs.retvar "$3" "($__g_x>>$__g_n&((1<<$__g_m)-1))"
}

__crypto_hash_sha384_sh_init() {
  local __g_i __g_j __g_r __g_s __g_k __g_w __g_x __g_y __g_z
  local __g_a __g_b __g_c __g_d __g_e __g_f __g_g __g_h __g_en __g_an __g_n
  local __g_s1 __g_s8 __g_sh7 __g_s19 __g_s61 __g_sh6
  local __g_r14 __g_r18 __g_r41 __g_a28 __g_a34 __g_a39 __g_var __g_locals=
  __g_j=0

  # _m0.._m127 are locals of the caller, eval'd there in one command.
  while [ $__g_j -lt 128 ]; do
    __g_locals="$__g_locals _m$__g_j"
    __g_j=$((__g_j + 1))
  done
  __CRYPTO_HASH_SHA384_SH_M_LOCALS=$__g_locals

  # Chunk 0 starts with the working registers for this block and the sixteen message words.
  __CRYPTO_HASH_SHA384_SH_BLOCK_0="_a=\$_H0;_b=\$_H1;_c=\$_H2;_d=\$_H3;_e=\$_H4;_f=\$_H5;_g=\$_H6;_h=\$_H7;"
  __g_s=
  __g_j=0
  while [ $__g_j -lt 16 ]; do
    __g_s="_w$__g_j=\$((_m$((8 * __g_j))<<56"
    __g_r=1
    while [ $__g_r -lt 8 ]; do
      __g_s="$__g_s|_m$((8 * __g_j + __g_r))<<$((56 - 8 * __g_r))"
      __g_r=$((__g_r + 1))
    done
    __CRYPTO_HASH_SHA384_SH_BLOCK_0="$__CRYPTO_HASH_SHA384_SH_BLOCK_0$__g_s));"
    __g_j=$((__g_j + 1))
  done

  # The eight names are the registers a..h; at round i register r lives in name
  # (r - i) mod 8.  A round overwrites only the names of the new e (register 4) and
  # new a (register 0); after 80 rounds the names are back where they started.
  set -- _a _b _c _d _e _f _g _h
  __g_i=0
  while [ $__g_i -lt 80 ]; do
    __g_n=$(((8 - __g_i % 8 + 0) % 8 + 1)); eval "__g_a=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 1) % 8 + 1)); eval "__g_b=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 2) % 8 + 1)); eval "__g_c=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 3) % 8 + 1)); eval "__g_d=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 4) % 8 + 1)); eval "__g_e=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 5) % 8 + 1)); eval "__g_f=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 6) % 8 + 1)); eval "__g_g=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 7) % 8 + 1)); eval "__g_h=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 3) % 8 + 1)); eval "__g_en=\${$__g_n}"
    __g_n=$(((8 - __g_i % 8 + 7) % 8 + 1)); eval "__g_an=\${$__g_n}"
    __g_w=_w$((__g_i % 16))
    __g_s=
    if [ $__g_i -ge 16 ]; then
      # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the ring of 16
      __g_x=_w$(((__g_i + 1) % 16))
      __g_y=_w$(((__g_i + 14) % 16))
      __g_z=_w$(((__g_i + 9) % 16))
      __crypto_hash_sha384_sh_rotr "$__g_x" 1 __g_s1
      __crypto_hash_sha384_sh_rotr "$__g_x" 8 __g_s8
      __crypto_hash_sha384_sh_shr "$__g_x" 7 __g_sh7
      __crypto_hash_sha384_sh_rotr "$__g_y" 19 __g_s19
      __crypto_hash_sha384_sh_rotr "$__g_y" 61 __g_s61
      __crypto_hash_sha384_sh_shr "$__g_y" 6 __g_sh6
      __g_s="$__g_w=\$(( $__g_w + $__g_z + ($__g_s1^$__g_s8^$__g_sh7) + ($__g_s19^$__g_s61^$__g_sh6) ));"
    fi
    __crypto_hash_sha384_sh_rotr "$__g_e" 14 __g_r14
    __crypto_hash_sha384_sh_rotr "$__g_e" 18 __g_r18
    __crypto_hash_sha384_sh_rotr "$__g_e" 41 __g_r41
    __crypto_hash_sha384_sh_rotr "$__g_a" 28 __g_a28
    __crypto_hash_sha384_sh_rotr "$__g_a" 34 __g_a34
    __crypto_hash_sha384_sh_rotr "$__g_a" 39 __g_a39
    data.array.get __CRYPTO_HASH_SHA384_SH_K $__g_i __g_k || return 2
    # t = h + K[i] + w[i] + Ch(e,f,g) + S1(e);  e += t;  a = t + Maj(a,b,c) + S0(a)
    __g_s="${__g_s}_t=\$(( ${__g_h}+${__g_k}+${__g_w}+(${__g_g}^(${__g_e}&(${__g_f}^${__g_g})))+(${__g_r14}^${__g_r18}^${__g_r41}) ));"
    __g_s="$__g_s$__g_en=\$(( $__g_en+_t ));"
    __g_s="$__g_s$__g_an=\$(( _t+($__g_a&$__g_b|$__g_c&($__g_a|$__g_b))+($__g_a28^$__g_a34^$__g_a39) ));"
    __g_var=__CRYPTO_HASH_SHA384_SH_BLOCK_$((__g_i / 10))
    eval "$__g_var=\"\${$__g_var}\$__g_s\""
    __g_i=$((__g_i + 1))
  done
  __CRYPTO_HASH_SHA384_SH_BLOCK_7="${__CRYPTO_HASH_SHA384_SH_BLOCK_7}_H0=\$((_H0+_a));_H1=\$((_H1+_b));_H2=\$((_H2+_c));_H3=\$((_H3+_d));_H4=\$((_H4+_e));_H5=\$((_H5+_f));_H6=\$((_H6+_g));_H7=\$((_H7+_h));"
  return 0
}

__crypto_hash_sha384_bytes() { # IN OUT
  data.array.local __CRYPTO_HASH_SHA384_SH_M
  data.array.isarray "$2" || return 2
  [ $# -eq 2 ] || return 2
  shlibs.isvarname "$1" "$2" || return 2
  [ -n "$__CRYPTO_HASH_SHA384_SH_BLOCK_0" ] || __crypto_hash_sha384_sh_init || return 2
  # every local starts with "_" so none can hide the caller's IN or OUT array
  local _i _n _o _v _t _a _b _c _d _e _f _g _h
  local _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7
  local _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  eval "local $__CRYPTO_HASH_SHA384_SH_M_LOCALS"

  # Work on a private copy: md_pad appends to its array, and IN and OUT may be the same.
  data.array.clear __CRYPTO_HASH_SHA384_SH_M || return 2
  data.array.length "$1" _n || return 2
  _i=0
  while [ "$_i" -lt "$_n" ]; do
    data.array.get "$1" "$_i" _v || return 2
    data.array.set __CRYPTO_HASH_SHA384_SH_M "$_i" "$_v" || return 2
    _i=$((_i + 1))
  done
  crypto.hash.md_pad __CRYPTO_HASH_SHA384_SH_M 128 16 || return 2
  data.array.length __CRYPTO_HASH_SHA384_SH_M _n || return 2

  data.array.get __CRYPTO_HASH_SHA384_SH_IV 0 _H0
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 1 _H1
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 2 _H2
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 3 _H3
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 4 _H4
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 5 _H5
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 6 _H6
  data.array.get __CRYPTO_HASH_SHA384_SH_IV 7 _H7

  _o=0
  while [ "$_o" -lt "$_n" ]; do
    # Dash cannot index an array in an arithmetic expression: copy this block's 128
    # bytes into fixed locals, then eval the generated assignment strings.
    _i=0
    _v=
    while [ "$_i" -lt 128 ]; do
      data.array.get __CRYPTO_HASH_SHA384_SH_M $((_o + _i)) _t || return 2
      str.isdigit "$_t" || return 2 # no caller text in the eval'd string
      _v="$_v _m$_i=$_t;"
      _i=$((_i + 1))
    done
    eval "$_v"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_0"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_1"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_2"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_3"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_4"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_5"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_6"
    eval "$__CRYPTO_HASH_SHA384_SH_BLOCK_7"
    _o=$((_o + 128))
  done
  data.bytes.fromwords 8 "$2" be "$_H0" "$_H1" "$_H2" "$_H3" "$_H4" "$_H5"
}
