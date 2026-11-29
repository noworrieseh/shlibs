shlibs.import data.array.isarray data.array.global
shlibs.import data.array.local

# crypto.sig internals for sh (dash), see DESIGN.md.  No public function here.
#
# dash has no arrays, no comma operator in arithmetic and no arithmetic assignment commands, so the
# big-integer code of _common/_common.bash is built differently here:
#
# - limb arrays are data.array.* proxies (NAME__a_n, NAME__a_0 ...);
# - the generated Montgomery formulas are emitted as shell *statements* ("_u=$((...));_c=$((...));")
#   rather than comma expressions, and run with one eval per field operation;
# - limbs that a formula works on are ordinary locals (prefixed by the formula's variable prefix).
#
# All numbers are little-endian limbs.  26 bits in the array-format helpers (bn_*, the RSA path);
# 29 bits in the generated-expression helpers (ff_*, the ECDSA path and the RSA exponentiation).

shlibs.import crypto.util str.replaceall data.array.clear data.array.fill data.array.length data.array.slice \
  data.array.append data.array.set data.array.unshift data.array.remove_at

__CRYPTO_SIG_RADIX=67108864
__CRYPTO_SIG_MASK=67108863

# __crypto_sig_sh_compile EXPR OUTVAR   an expression list as emitted by the generators (comma
# separated assignments, possibly with +=, &= or >>=) as eval-able shell statements.  Called when a
# formula is generated, not on the hot path.  OUTVAR must be a valid name.
__crypto_sig_sh_compile() {
  local __csc_rest=$1 __csc_item __csc_lhs __csc_rhs __csc_op __csc_out=
  while [ -n "$__csc_rest" ]; do
    case $__csc_rest in
      *,*) __csc_item=${__csc_rest%%,*}; __csc_rest=${__csc_rest#*,} ;;
      *) __csc_item=$__csc_rest; __csc_rest= ;;
    esac
    case $__csc_item in ''|1) continue ;; *=*) ;; *) continue ;; esac
    __csc_lhs=${__csc_item%%=*}; __csc_rhs=${__csc_item#*=}; __csc_op=
    # __csc_lhs still ends in the operator, e.g. "_t0&" for "_t0&=67108863".
    case $__csc_lhs in
      *'>>') __csc_lhs=${__csc_lhs%>>}; __csc_op='>>' ;;
      *'<<') __csc_lhs=${__csc_lhs%<<}; __csc_op='<<' ;;
      *'+') __csc_lhs=${__csc_lhs%+}; __csc_op=+ ;;
      *'-') __csc_lhs=${__csc_lhs%-}; __csc_op=- ;;
      *'&') __csc_lhs=${__csc_lhs%&}; __csc_op='&' ;;
      *'|') __csc_lhs=${__csc_lhs%|}; __csc_op='|' ;;
      *'^') __csc_lhs=${__csc_lhs%^}; __csc_op='^' ;;
      *'*') __csc_lhs=${__csc_lhs%\*}; __csc_op='*' ;;
      *'/') __csc_lhs=${__csc_lhs%/}; __csc_op='/' ;;
    esac
    if [ -n "$__csc_op" ]; then
      __csc_out="$__csc_out$__csc_lhs=\$(( $__csc_lhs $__csc_op ($__csc_rhs) ));"
    else
      __csc_out="$__csc_out$__csc_lhs=\$(( $__csc_rhs ));"
    fi
  done
  shlibs.retvar "$2" "$__csc_out"
}

# __crypto_sig_sh_list ARRAY N OUTVAR   N limbs of ARRAY as a space separated list (missing limbs 0).
__crypto_sig_sh_list() {
  local __csl_name=$1 __csl_n=$2 __csl_i=0 __csl_v __csl_s=
  while [ "$__csl_i" -lt "$__csl_n" ]; do
    eval "__csl_v=\${${__csl_name}__a_$__csl_i:-0}"
    __csl_s="${__csl_s:+$__csl_s }$__csl_v"
    __csl_i=$((__csl_i + 1))
  done
  shlibs.retvar "$3" "$__csl_s"
}

# __crypto_sig_sh_declnames PREFIXES N OUTVAR   a "local NAME0 NAME1 ..." command for the caller to
# eval (local inside this helper would belong to the helper, not to the caller).
__crypto_sig_sh_declnames() {
  local __csd_prefix __csd_i __csd_names=
  for __csd_prefix in $1; do
    __csd_i=0
    while [ "$__csd_i" -lt "$2" ]; do
      __csd_names="$__csd_names $__csd_prefix$__csd_i"
      __csd_i=$((__csd_i + 1))
    done
  done
  shlibs.retvar "$3" "local$__csd_names"
}

# __crypto_sig_sh_scalar_list PREFIX N OUTVAR   PREFIX0.. as a space separated list.
__crypto_sig_sh_scalar_list() {
  local __csl_prefix=$1 __csl_n=$2 __csl_i=0 __csl_v __csl_s=
  while [ "$__csl_i" -lt "$__csl_n" ]; do
    eval "__csl_v=\${$__csl_prefix$__csl_i}"
    __csl_s="${__csl_s:+$__csl_s }$__csl_v"
    __csl_i=$((__csl_i + 1))
  done
  shlibs.retvar "$3" "$__csl_s"
}

# ---------------------------------------------------------------------------
# Byte and limb conversions
# ---------------------------------------------------------------------------

__crypto_sig_bn_from_bytes() { __crypto_sig_ff_from_bytes "$1" 26 "$3" "$2"; }

# __crypto_sig_ff_from_bytes BYTES B N OUT   big-endian bytes -> N limbs of B bits; status 1 if the
# number does not fit.
__crypto_sig_ff_from_bytes() {
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$4" || return 2
  local __ffb_name=$1 __ffb_b=$2 __ffb_n=$3 __ffb_out=$4
  local __ffb_total __ffb_i __ffb_j=0 __ffb_acc=0 __ffb_bits=0 __ffb_v
  local __ffb_mask=$(( (1 << $2) - 1 ))
  eval "__ffb_total=\${${__ffb_name}__a_n:-0}"
  [ -n "$__ffb_total" ] || __ffb_total=0
  __ffb_i=$((__ffb_total - 1))
  while [ "$__ffb_i" -ge 0 ]; do
    eval "__ffb_v=\${${__ffb_name}__a_$__ffb_i}"
    __ffb_acc=$((__ffb_acc | __ffb_v << __ffb_bits))
    __ffb_bits=$((__ffb_bits + 8))
    if [ "$__ffb_bits" -ge "$__ffb_b" ]; then
      eval "__ffb_r$__ffb_j=\$((__ffb_acc & __ffb_mask))"
      __ffb_j=$((__ffb_j + 1))
      __ffb_acc=$((__ffb_acc >> __ffb_b))
      __ffb_bits=$((__ffb_bits - __ffb_b))
    fi
    __ffb_i=$((__ffb_i - 1))
  done
  eval "__ffb_r$__ffb_j=\$__ffb_acc"
  __ffb_j=$((__ffb_j + 1))
  __ffb_i=$__ffb_j
  while [ "$__ffb_i" -lt "$__ffb_n" ]; do
    eval "__ffb_r$__ffb_i=0"
    __ffb_i=$((__ffb_i + 1))
  done
  [ "$__ffb_j" -le "$__ffb_n" ] || return 1
  __ffb_i=$__ffb_n
  while [ "$__ffb_i" -lt "$__ffb_j" ]; do
    eval "__ffb_v=\$__ffb_r$__ffb_i"
    [ "$__ffb_v" -eq 0 ] || return 1
    __ffb_i=$((__ffb_i + 1))
  done
  __crypto_sig_sh_scalar_list __ffb_r "$__ffb_n" __ffb_list || return 2
  eval "set -- $__ffb_list"
  data.array.isarray "$__ffb_out" || data.array.global "$__ffb_out"   # an internal output: made here if new
  data.array.fill "$__ffb_out" "$@"
}

# __crypto_sig_ff_to_bytes LIMBS B WIDTH OUT   limbs (each below 2^B) -> WIDTH big-endian bytes.
__crypto_sig_ff_to_bytes() {
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$4" || return 2
  local __ftb_name=$1 __ftb_b=$2 __ftb_width=$3 __ftb_out=$4
  local __ftb_total __ftb_i __ftb_j=0 __ftb_acc=0 __ftb_bits=0 __ftb_v
  data.array.length "$__ftb_name" __ftb_total || return 2
  data.array.isarray "$__ftb_out" || data.array.global "$__ftb_out"   # an internal output: made here if new
  data.array.clear "$__ftb_out" || return 2
  __ftb_i=0
  while [ "$__ftb_i" -lt "$__ftb_width" ]; do
    data.array.append "$__ftb_out" 0 || return 2
    __ftb_i=$((__ftb_i + 1))
  done
  __ftb_i=$((__ftb_width - 1))
  while [ "$__ftb_i" -ge 0 ]; do
    if [ "$__ftb_bits" -lt 8 ] && [ "$__ftb_j" -lt "$__ftb_total" ]; then
      eval "__ftb_v=\${${__ftb_name}__a_$__ftb_j:-0}"
      __ftb_acc=$((__ftb_acc | __ftb_v << __ftb_bits))
      __ftb_bits=$((__ftb_bits + __ftb_b))
      __ftb_j=$((__ftb_j + 1))
    fi
    data.array.set "$__ftb_out" "$__ftb_i" $((__ftb_acc & 255)) || return 2
    __ftb_acc=$((__ftb_acc >> 8))
    __ftb_bits=$((__ftb_bits - 8))
    __ftb_i=$((__ftb_i - 1))
  done
}

# __crypto_sig_ff_load PREFIX ARRAY N / __crypto_sig_ff_store PREFIX N ARRAY   limbs between a proxy
# array and the caller's scalar variables PREFIX0..
__crypto_sig_ff_load() {
  local __ffl_name=$2 __ffl_n=$3 __ffl_i=0 __ffl_v
  while [ "$__ffl_i" -lt "$__ffl_n" ]; do
    eval "__ffl_v=\${${__ffl_name}__a_$__ffl_i:-0}"
    eval "$1$__ffl_i=\$__ffl_v"
    __ffl_i=$((__ffl_i + 1))
  done
}

__crypto_sig_ff_store() {
  local __ffs_name=$3 __ffs_n=$2 __ffs_i=0 __ffs_v __ffs_s=
  while [ "$__ffs_i" -lt "$__ffs_n" ]; do
    eval "__ffs_v=\${$1$__ffs_i}"
    __ffs_s="${__ffs_s:+$__ffs_s }$__ffs_v"
    __ffs_i=$((__ffs_i + 1))
  done
  if [ -n "$__ffs_s" ]; then eval "set -- $__ffs_s"; else set --; fi
  data.array.isarray "$__ffs_name" || data.array.global "$__ffs_name"   # an internal output: made here if new
  data.array.fill "$__ffs_name" "$@"
}

# __crypto_sig_ff_less A B   status 0 when the limb arrays A and B (same length, fully carried) have
# A < B.
__crypto_sig_ff_less() {
  local __ffl_a=$1 __ffl_b=$2 __ffl_i __ffl_av __ffl_bv
  data.array.length "$__ffl_a" __ffl_i || return 2
  __ffl_i=$((__ffl_i - 1))
  while [ "$__ffl_i" -ge 0 ]; do
    eval "__ffl_av=\${${__ffl_a}__a_$__ffl_i:-0} __ffl_bv=\${${__ffl_b}__a_$__ffl_i:-0}"
    [ "$__ffl_av" -lt "$__ffl_bv" ] && return 0
    [ "$__ffl_av" -gt "$__ffl_bv" ] && return 1
    __ffl_i=$((__ffl_i - 1))
  done
  return 1
}

# ---------------------------------------------------------------------------
# generating the formulas
# ---------------------------------------------------------------------------

# __crypto_sig_ff_gen MOD N B OUT_MUL OUT_SQR [F G H]   formulas for H = F*G/R and H = F*F/R mod MOD.
# MOD is a proxy array of B-bit limbs (signed digits are allowed: they sum to the modulus).
__crypto_sig_ff_gen() {
  local __cfg_mod=$1 __cfg_n=$2 __cfg_b=$3 __cfg_f=${6:-F} __cfg_g=${7:-G} __cfg_h=${8:-H}
  local __cfg_mask=$(( (1 << $3) - 1 )) __cfg_m0=0 __cfg_x=1 __cfg_n0 __cfg_k __cfg_i __cfg_j
  local __cfg_lo __cfg_hi __cfg_mj __cfg_red __cfg_s __cfg_e __cfg_instr
  local __cfg_mulx= __cfg_sqrx= __cfg_final __cfg_dst
  eval "__cfg_m0=\${${__cfg_mod}__a_0:-0}"
  __cfg_k=0
  while [ "$__cfg_k" -lt 6 ]; do
    __cfg_x=$(( __cfg_x * (2 - __cfg_m0 * __cfg_x) & __cfg_mask ))
    __cfg_k=$((__cfg_k + 1))
  done
  __cfg_n0=$(( (__cfg_mask + 1 - __cfg_x) & __cfg_mask ))
  __cfg_k=0
  while [ "$__cfg_k" -lt $((2 * __cfg_n - 1)) ]; do
    __cfg_lo=$((__cfg_k - __cfg_n + 1)); [ "$__cfg_lo" -lt 1 ] && __cfg_lo=1
    __cfg_hi=$__cfg_k; [ "$__cfg_hi" -gt $((__cfg_n - 1)) ] && __cfg_hi=$((__cfg_n - 1))
    __cfg_red=
    __cfg_j=$__cfg_lo
    while [ "$__cfg_j" -le "$__cfg_hi" ]; do
      eval "__cfg_mj=\${${__cfg_mod}__a_$__cfg_j:-0}"
      [ "$__cfg_mj" -eq 0 ] || __cfg_red="$__cfg_red+_q$((__cfg_k - __cfg_j))*$__cfg_mj"
      __cfg_j=$((__cfg_j + 1))
    done
    __cfg_lo=$((__cfg_k - __cfg_n + 1)); [ "$__cfg_lo" -lt 0 ] && __cfg_lo=0
    __cfg_hi=$__cfg_k; [ "$__cfg_hi" -gt $((__cfg_n - 1)) ] && __cfg_hi=$((__cfg_n - 1))
    __cfg_s= __cfg_e=
    __cfg_i=$__cfg_lo
    while [ "$__cfg_i" -le "$__cfg_hi" ]; do
      __cfg_j=$((__cfg_k - __cfg_i))
      __cfg_s="$__cfg_s+$__cfg_f$__cfg_i*$__cfg_g$__cfg_j"
      [ "$__cfg_i" -lt "$__cfg_j" ] && __cfg_e="$__cfg_e+$__cfg_f$__cfg_i*$__cfg_f$__cfg_j"
      __cfg_i=$((__cfg_i + 1))
    done
    [ -z "$__cfg_e" ] || __cfg_e="+2*(${__cfg_e#+})"
    [ $((__cfg_k & 1)) -ne 0 ] || __cfg_e="$__cfg_e+$__cfg_f$((__cfg_k / 2))*$__cfg_f$((__cfg_k / 2))"
    [ "$__cfg_k" -eq 0 ] || { __cfg_s="_c$__cfg_s" __cfg_e="_c$__cfg_e"; }
    __cfg_s="${__cfg_s#+}$__cfg_red" __cfg_e="${__cfg_e#+}$__cfg_red"
    if [ "$__cfg_k" -lt "$__cfg_n" ]; then
      __cfg_mulx="$__cfg_mulx""_u=$__cfg_s,_q$__cfg_k=(_u&$__cfg_mask)*$__cfg_n0&$__cfg_mask,_c=_u+_q$__cfg_k*$__cfg_m0>>$__cfg_b,"
      __cfg_sqrx="$__cfg_sqrx""_u=$__cfg_e,_q$__cfg_k=(_u&$__cfg_mask)*$__cfg_n0&$__cfg_mask,_c=_u+_q$__cfg_k*$__cfg_m0>>$__cfg_b,"
    else
      __cfg_i=$((__cfg_k - __cfg_n))
      __cfg_mulx="$__cfg_mulx""_t$__cfg_i=$__cfg_s,_c=_t$__cfg_i>>$__cfg_b,_t$__cfg_i&=$__cfg_mask,"
      __cfg_sqrx="$__cfg_sqrx""_t$__cfg_i=$__cfg_e,_c=_t$__cfg_i>>$__cfg_b,_t$__cfg_i&=$__cfg_mask,"
    fi
    __cfg_k=$((__cfg_k + 1))
  done
  __cfg_final="$__cfg_h$((__cfg_n - 1))=_c"
  __cfg_i=0
  while [ "$__cfg_i" -lt $((__cfg_n - 1)) ]; do
    __cfg_final="$__cfg_final,$__cfg_h$__cfg_i=_t$__cfg_i"
    __cfg_i=$((__cfg_i + 1))
  done
  __crypto_sig_sh_compile "$__cfg_mulx$__cfg_final" __cfg_mul || return 2
  __crypto_sig_sh_compile "$__cfg_sqrx$__cfg_final" __cfg_sqr || return 2
  eval "$4=\$__cfg_mul $5=\$__cfg_sqr"
}

# __crypto_sig_ff_op VAR TEMPLATE H [F [G]]   append TEMPLATE, specialised, to VAR.
__crypto_sig_ff_op() {
  eval "__cfo_e=\${$1}"
  __cfo_s=$2
  str.replaceall __cfo_s H "$3" || :
  str.replaceall __cfo_s F "${4:-}" || :
  str.replaceall __cfo_s G "${5:-}" || :
  __cfo_e="$__cfo_e$__cfo_s"
  shlibs.retvar "$1" "$__cfo_e"
}

# __crypto_sig_ff_lin VAR MOD N B H EXPR K   append  H = EXPR + K*MOD, carried.  EXPR is written for
# one limb with # as the limb number.
__crypto_sig_ff_lin() {
  eval "__cfl_e=\${$1}"
  local __cfl_mod=$2 __cfl_n=$3 __cfl_b=$4 __cfl_h=$5 __cfl_expr=$6 __cfl_k=$7
  local __cfl_mask=$(( (1 << $4) - 1 )) __cfl_i __cfl_v __cfl_m __cfl_s= __cfl_instr= __cfl_expr_i=
  __cfl_i=0
  while [ "$__cfl_i" -lt "$__cfl_n" ]; do
    __cfl_expr_i=$__cfl_expr
    str.replaceall __cfl_expr_i '#' "$__cfl_i" || :
    __cfl_s="_t$__cfl_i=$__cfl_expr_i"
    eval "__cfl_m=\${${__cfl_mod}__a_$__cfl_i:-0}"
    __cfl_v=$(( $__cfl_k * __cfl_m ))
    [ "$__cfl_v" -eq 0 ] || __cfl_s="$__cfl_s+$__cfl_v"
    __cfl_instr="$__cfl_instr$__cfl_s,"
    __cfl_i=$((__cfl_i + 1))
  done
  __cfl_i=0
  while [ "$__cfl_i" -lt $((__cfl_n - 1)) ]; do
    __cfl_instr="$__cfl_instr""_t$((__cfl_i + 1))+=_t$__cfl_i>>$__cfl_b,_t$__cfl_i&=$__cfl_mask,"
    __cfl_i=$((__cfl_i + 1))
  done
  __cfl_i=0
  while [ "$__cfl_i" -lt "$__cfl_n" ]; do
    __cfl_instr="$__cfl_instr$__cfl_h$__cfl_i=_t$__cfl_i,"
    __cfl_i=$((__cfl_i + 1))
  done
  __crypto_sig_sh_compile "$__cfl_instr" __cfl_stmts || return 2
  __cfl_e="$__cfl_e$__cfl_stmts"
  shlibs.retvar "$1" "$__cfl_e"
}

# __crypto_sig_ff_zt VAR MULTEMPLATE MOD N SRC ONE TMP   append _zt = (SRC is 0 mod MOD).
__crypto_sig_ff_zt() {
  eval "__cfz_e=\${$1}"
  __crypto_sig_ff_op "$1" "$2" "$7" "$5" "$6" || return 2
  eval "__cfz_e=\${$1}"
  local __cfz_mod=$3 __cfz_n=$4 __cfz_i __cfz_m __cfz_a= __cfz_b=
  __cfz_i=0
  while [ "$__cfz_i" -lt "$__cfz_n" ]; do
    eval "__cfz_m=\${${__cfz_mod}__a_$__cfz_i:-0}"
    __cfz_a="$__cfz_a|$7$__cfz_i"
    __cfz_b="$__cfz_b&&$7$__cfz_i==$__cfz_m"
    __cfz_i=$((__cfz_i + 1))
  done
  __cfz_e="$__cfz_e""_zt=\$(( (${__cfz_a#|})==0 || (${__cfz_b#&&}) ));"
  shlibs.retvar "$1" "$__cfz_e"
}

# __crypto_sig_ff_r2 MOD N B SQR_EXPR MUL_EXPR ACC BASE OUT_RM
# Leaves R^2 mod MOD (lazy) in the caller's scalars ACC0.., and R mod MOD (reduced) in OUT_RM.
__crypto_sig_ff_r2() {
  local __r2_mod=$1 __r2_n=$2 __r2_b=$3 __r2_sqname=$4 __r2_mulname=$5
  local __r2_acc=$6 __r2_base=$7 __r2_rm=$8
  local __r2_mask=$(( (1 << $3) - 1 )) __r2_e=$(( $2 * $3 ))
  local __r2_i __r2_k __r2_l=0 __r2_v __r2_c __r2_tmp __r2_sq __r2_mul
  eval "__r2_sq=\${$__r2_sqname} __r2_mul=\${$__r2_mulname}"
  __crypto_sig_sh_declnames "__r2_x __r2_mm" "$__r2_n" __r2_decl || return 2
  eval "$__r2_decl"
  __r2_i=0
  while [ "$__r2_i" -lt "$__r2_n" ]; do
    eval "__r2_v=\${${__r2_mod}__a_$__r2_i:-0}"
    eval "__r2_mm$__r2_i=\$__r2_v"
    __r2_i=$((__r2_i + 1))
  done
  __r2_i=$((__r2_n - 1))
  while [ "$__r2_i" -ge 0 ]; do
    eval "__r2_v=\$__r2_mm$__r2_i"
    if [ "$__r2_v" -ne 0 ]; then
      __r2_l=$((__r2_i * __r2_b))
      while [ "$__r2_v" -ne 0 ]; do __r2_l=$((__r2_l + 1)); __r2_v=$((__r2_v >> 1)); done
      break
    fi
    __r2_i=$((__r2_i - 1))
  done
  [ "$__r2_l" -gt 1 ] && [ $((__r2_l + 2)) -le "$__r2_e" ] || return 1
  __r2_c=0
  __r2_i=0
  while [ "$__r2_i" -lt "$__r2_n" ]; do
    eval "__r2_v=\$__r2_mm$__r2_i"
    if [ "$__r2_i" -eq $((__r2_l / __r2_b)) ]; then __r2_tmp=$((1 << (__r2_l % __r2_b))); else __r2_tmp=0; fi
    __r2_v=$((__r2_tmp - __r2_v - __r2_c))
    if [ "$__r2_v" -lt 0 ]; then __r2_c=1; else __r2_c=0; fi
    eval "__r2_x$__r2_i=\$((__r2_v & __r2_mask))"
    __r2_i=$((__r2_i + 1))
  done
  __r2_k=$__r2_l
  while [ "$__r2_k" -le "$__r2_e" ]; do
    if [ "$__r2_k" -eq "$__r2_e" ]; then
      __crypto_sig_sh_scalar_list __r2_x "$__r2_n" __r2_list || return 2
      eval "set -- $__r2_list"
      data.array.isarray "$__r2_rm" || data.array.global "$__r2_rm"   # an internal output: made here if new
      data.array.fill "$__r2_rm" "$@" || return 2
    fi
    __r2_c=0
    __r2_i=0
    while [ "$__r2_i" -lt "$__r2_n" ]; do
      eval "__r2_v=\$__r2_x$__r2_i"
      __r2_v=$((__r2_v << 1 | __r2_c))
      __r2_c=$((__r2_v >> __r2_b))
      eval "__r2_x$__r2_i=\$((__r2_v & __r2_mask))"
      __r2_i=$((__r2_i + 1))
    done
    __r2_cmp=0
    __r2_i=$((__r2_n - 1))
    while [ "$__r2_i" -ge 0 ] && [ "$__r2_cmp" -eq 0 ]; do
      eval "__r2_v=\$__r2_x$__r2_i __r2_tmp=\$__r2_mm$__r2_i"
      if [ "$__r2_v" -lt "$__r2_tmp" ]; then __r2_cmp=-1
      elif [ "$__r2_v" -gt "$__r2_tmp" ]; then __r2_cmp=1; fi
      __r2_i=$((__r2_i - 1))
    done
    if [ "$__r2_cmp" -ge 0 ]; then
      __r2_c=0
      __r2_i=0
      while [ "$__r2_i" -lt "$__r2_n" ]; do
        eval "__r2_v=\$__r2_x$__r2_i __r2_tmp=\$__r2_mm$__r2_i"
        __r2_v=$((__r2_v - __r2_tmp - __r2_c))
        if [ "$__r2_v" -lt 0 ]; then __r2_c=1; else __r2_c=0; fi
        eval "__r2_x$__r2_i=\$((__r2_v & __r2_mask))"
        __r2_i=$((__r2_i + 1))
      done
    fi
    __r2_k=$((__r2_k + 1))
  done
  __r2_i=0
  while [ "$__r2_i" -lt "$__r2_n" ]; do
    eval "__r2_v=\$__r2_x$__r2_i"
    eval "$__r2_acc$__r2_i=\$__r2_v $__r2_base$__r2_i=\$__r2_v"
    __r2_i=$((__r2_i + 1))
  done
  __r2_k=0
  while [ $((__r2_e >> __r2_k)) -gt 1 ]; do __r2_k=$((__r2_k + 1)); done
  __r2_k=$((__r2_k - 1))
  while [ "$__r2_k" -ge 0 ]; do
    eval "$__r2_sq"
    if [ $((__r2_e >> __r2_k & 1)) -ne 0 ]; then eval "$__r2_mul"; fi
    __r2_k=$((__r2_k - 1))
  done
  return 0
}

# ---------------------------------------------------------------------------
# RSA public operation with the generated arithmetic (26-bit limbs)
# ---------------------------------------------------------------------------

__crypto_sig_bn_compare() { # A B OUT
  local __bc_a=$1 __bc_b=$2 __bc_out=$3 __bc_na __bc_nb __bc_i __bc_av __bc_bv __bc_cmp=0
  data.array.length "$__bc_a" __bc_na || return 2
  data.array.length "$__bc_b" __bc_nb || return 2
  if [ "$__bc_na" -gt "$__bc_nb" ]; then __bc_i=$__bc_na; else __bc_i=$__bc_nb; fi
  __bc_i=$((__bc_i - 1))
  while [ "$__bc_i" -ge 0 ] && [ "$__bc_cmp" -eq 0 ]; do
    if [ "$__bc_i" -lt "$__bc_na" ]; then eval "__bc_av=\${${__bc_a}__a_$__bc_i:-0}"; else __bc_av=0; fi
    if [ "$__bc_i" -lt "$__bc_nb" ]; then eval "__bc_bv=\${${__bc_b}__a_$__bc_i:-0}"; else __bc_bv=0; fi
    if [ "$__bc_av" -gt "$__bc_bv" ]; then __bc_cmp=1
    elif [ "$__bc_av" -lt "$__bc_bv" ]; then __bc_cmp=-1; fi
    __bc_i=$((__bc_i - 1))
  done
  shlibs.retvar "$__bc_out" "$__bc_cmp"
}

__crypto_sig_bn_pow_public() { # BASE EXP_BYTES MOD OUT_BYTES   (BASE, MOD: 26-bit limbs; MOD odd)
  data.array.local __bp_m_arr __bp_one __bp_res
  local __bp_base=$1 __bp_exp=$2 __bp_mod=$3 __bp_out=$4
  local __bp_count __bp_n __bp_i __bp_bit __bp_l=0 __bp_v __bp_on=0 __bp_cmp
  local __bp_sq= __bp_ml= __bp_list
  data.array.length "$__bp_mod" __bp_count || return 2
  [ "$__bp_count" -gt 0 ] || return 1
  eval "__bp_v=\${${__bp_mod}__a_0:-0}"
  [ $((__bp_v & 1)) -eq 1 ] || return 1
  __crypto_sig_bn_compare "$__bp_base" "$__bp_mod" __bp_cmp || return 2
  [ "$__bp_cmp" -lt 0 ] || return 1
  __bp_i=$((__bp_count - 1))
  while [ "$__bp_i" -ge 0 ]; do
    eval "__bp_v=\${${__bp_mod}__a_$__bp_i:-0}"
    if [ "$__bp_v" -ne 0 ]; then
      __bp_l=$((__bp_i * 26))
      while [ "$__bp_v" -ne 0 ]; do __bp_l=$((__bp_l + 1)); __bp_v=$((__bp_v >> 1)); done
      break
    fi
    __bp_i=$((__bp_i - 1))
  done
  [ "$__bp_l" -gt 1 ] || return 1
  __bp_n=$(( (__bp_l + 2 + 25) / 26 ))
  data.array.clear __bp_m_arr
  __bp_i=0
  while [ "$__bp_i" -lt "$__bp_n" ]; do
    eval "__bp_v=\${${__bp_mod}__a_$__bp_i:-0}"
    data.array.append __bp_m_arr "$__bp_v" || return 2
    __bp_i=$((__bp_i + 1))
  done
  __crypto_sig_sh_declnames "_ra _rb _t _q" "$__bp_n" __bp_decl || return 2
  eval "$__bp_decl"
  local _u=0 _c=0
  __crypto_sig_ff_gen __bp_m_arr "$__bp_n" 26 __bp_ml __bp_sq _ra _rb _ra || return 2
  __crypto_sig_ff_r2 __bp_m_arr "$__bp_n" 26 __bp_sq __bp_ml _ra _rb __bp_rm || return 1
  __crypto_sig_ff_load _rb "$__bp_base" "$__bp_n" || return 2
  eval "$__bp_ml"
  __crypto_sig_ff_store _ra "$__bp_n" __bp_res || return 2
  __crypto_sig_ff_load _rb __bp_res "$__bp_n" || return 2
  __crypto_sig_ff_load _ra __bp_rm "$__bp_n" || return 2
  data.array.length "$__bp_exp" __bp_total || return 2
  __bp_i=0
  while [ "$__bp_i" -lt "$__bp_total" ]; do
    eval "__bp_v=\${${__bp_exp}__a_$__bp_i:-0}"
    __bp_bit=7
    while [ "$__bp_bit" -ge 0 ]; do
      [ "$__bp_on" -eq 0 ] || eval "$__bp_sq"
      if [ $((__bp_v >> __bp_bit & 1)) -ne 0 ]; then
        eval "$__bp_ml"
        __bp_on=1
      fi
      __bp_bit=$((__bp_bit - 1))
    done
    __bp_i=$((__bp_i + 1))
  done
  data.array.clear __bp_one
  __bp_i=0
  while [ "$__bp_i" -lt "$__bp_n" ]; do
    __bp_v=0; [ "$__bp_i" -eq 0 ] && __bp_v=1
    data.array.append __bp_one "$__bp_v" || return 2
    __bp_i=$((__bp_i + 1))
  done
  __crypto_sig_ff_load _rb __bp_one "$__bp_n" || return 2
  eval "$__bp_ml"
  __crypto_sig_ff_store _ra "$__bp_n" __bp_res || return 2
  __crypto_sig_sh_list __bp_res "$__bp_n" __bp_rl || return 2
  __crypto_sig_sh_list __bp_m_arr "$__bp_n" __bp_mlist || return 2
  if [ "$__bp_rl" = "$__bp_mlist" ]; then
    __bp_i=0
    while [ "$__bp_i" -lt "$__bp_n" ]; do
      data.array.set __bp_res "$__bp_i" 0 || return 2
      __bp_i=$((__bp_i + 1))
    done
  fi
  __crypto_sig_ff_to_bytes __bp_res 26 "$(( (__bp_count * 26 + 7) / 8 ))" "$__bp_out"
}

__crypto_sig_rsa_public_op() { # N E SIGNATURE_BYTES OUT_BYTES
  data.array.local __rpo_result
  local __rpo_n=$1 __rpo_e=$2 __rpo_sig=$3 __rpo_out=$4
  local __rpo_limbs __rpo_top __rpo_bits=0 __rpo_width __rpo_i
  data.array.length "$__rpo_n" __rpo_limbs || return 2
  [ "$__rpo_limbs" -gt 0 ] || return 1
  __crypto_sig_bn_from_bytes "$__rpo_sig" __rpo_base "$__rpo_limbs" || return 1
  __crypto_sig_bn_pow_public __rpo_base "$__rpo_e" "$__rpo_n" __rpo_result || return 1
  eval "__rpo_top=\${${__rpo_n}__a_$((__rpo_limbs - 1)):-0}"
  while [ "$__rpo_top" -ne 0 ]; do __rpo_bits=$((__rpo_bits + 1)); __rpo_top=$((__rpo_top >> 1)); done
  __rpo_width=$(( ((__rpo_limbs - 1) * 26 + __rpo_bits + 7) / 8 ))
  data.array.length __rpo_result __rpo_i || return 2
  while [ "$__rpo_i" -gt "$__rpo_width" ]; do
    data.array.remove_at __rpo_result 0 || return 2
    __rpo_i=$((__rpo_i - 1))
  done
  while [ "$__rpo_i" -lt "$__rpo_width" ]; do
    data.array.unshift __rpo_result 0 || return 2
    __rpo_i=$((__rpo_i + 1))
  done
  __crypto_na_copy __rpo_result "$__rpo_out"
}
