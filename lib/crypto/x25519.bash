
# See x25519 for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/x25519"; return; fi

shlibs.import crypto.util

# ---------------------------------------------------------------------------
# X25519 (field arithmetic over 2^255-19 with 16 x 16-bit limbs)
# ---------------------------------------------------------------------------

__crypto_fe_norm() { # NAME
  local -n _fn_a=$1
  local i carry v
  while :; do
    carry=0
    for ((i = 0; i < 16; i++)); do
      v=$(( _fn_a[i] + carry ))
      _fn_a[i]=$(( v & 0xffff ))
      carry=$(( v >> 16 ))
    done
    (( carry == 0 )) && break
    _fn_a[0]=$(( _fn_a[0] + carry * 38 ))
  done
}

__crypto_fe_reduce() { # NAME
  local -n _fr_a=$1
  __crypto_fe_norm _fr_a
  local -a p=(0xffed 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0xffff 0x7fff)
  local i ge borrow d
  while :; do
    ge=1
    for ((i = 15; i >= 0; i--)); do
      if (( _fr_a[i] > p[i] )); then ge=1; break; fi
      if (( _fr_a[i] < p[i] )); then ge=0; break; fi
    done
    (( ge )) || break
    borrow=0
    for ((i = 0; i < 16; i++)); do
      d=$(( _fr_a[i] - p[i] - borrow ))
      if (( d < 0 )); then d=$((d + 0x10000)); borrow=1; else borrow=0; fi
      _fr_a[i]=$d
    done
  done
}

__crypto_fe_add() { # OUT A B
  local -n _fa_o=$1 _fa_a=$2 _fa_b=$3
  local i
  _fa_o=()
  for ((i = 0; i < 16; i++)); do _fa_o+=("$(( _fa_a[i] + _fa_b[i] ))"); done
  __crypto_fe_norm _fa_o
}

__crypto_fe_sub() { # OUT A B (mod p, inputs < 2p)
  local -n _fs_o=$1 _fs_a=$2 _fs_b=$3
  local i
  _fs_o=()
  for ((i = 0; i < 16; i++)); do _fs_o+=("$(( _fs_a[i] - _fs_b[i] ))"); done
  _fs_o[0]=$(( _fs_o[0] + 0x1ffda ))
  for ((i = 1; i < 15; i++)); do _fs_o[i]=$(( _fs_o[i] + 0x1fffe )); done
  _fs_o[15]=$(( _fs_o[15] + 0xfffe ))
  __crypto_fe_norm _fs_o
}

__crypto_fe_mul() { # OUT A B
  local -n _fm_o=$1 _fm_a=$2 _fm_b=$3
  local -a t=()
  local i j ai carry
  for ((i = 0; i < 33; i++)); do t+=(0); done
  for ((i = 0; i < 16; i++)); do
    ai=${_fm_a[i]}
    (( ai == 0 )) && continue
    for ((j = 0; j < 16; j++)); do
      t[i+j]=$(( t[i+j] + ai * _fm_b[j] ))
    done
  done
  for ((i = 0; i < 32; i++)); do
    carry=$(( t[i] >> 16 ))
    t[i]=$(( t[i] & 0xffff ))
    t[i+1]=$(( t[i+1] + carry ))
  done

  local -a r=()
  for ((i = 0; i < 16; i++)); do
    r+=("$(( t[i] + 38 * t[i+16] ))")
  done
  _fm_o=("${r[@]}")
  __crypto_fe_norm _fm_o
  __crypto_fe_reduce _fm_o
}

__crypto_fe_sq() { # OUT A
  local -n _fq_o=$1 _fq_a=$2
  __crypto_fe_mul _fq_o _fq_a _fq_a
}

__crypto_fe_from_bytes() { # BYTES OUT
  local -n _ff_b=$1 _ff_o=$2
  local i
  _ff_o=()
  for ((i = 0; i < 16; i++)); do
    _ff_o+=("$(( _ff_b[i*2] | (_ff_b[i*2+1] << 8) ))")
  done
  __crypto_fe_reduce _ff_o
}

__crypto_fe_to_bytes() { # A OUT
  local -n _ft_a=$1 _ft_o=$2
  local -a t=("${_ft_a[@]}")
  __crypto_fe_reduce t
  _ft_o=()
  local i
  for ((i = 0; i < 16; i++)); do
    _ft_o+=("$(( t[i] & 255 ))" "$(( (t[i] >> 8) & 255 ))")
  done
}

__crypto_fe_cswap() { # SWAP A B
  local swap=$1
  local -n _fc_a=$2 _fc_b=$3
  (( swap == 0 )) && return 0
  local i t
  for ((i = 0; i < 16; i++)); do
    t=${_fc_a[i]}; _fc_a[i]=${_fc_b[i]}; _fc_b[i]=$t
  done
}

__crypto_fe_inv() { # OUT A  (a^(p-2))
  local -n _fi_o=$1 _fi_a=$2
  local -a result one exp
  __crypto_zero 16 result
  result[0]=1
  exp=(0xeb)
  local i bit
  for ((i = 0; i < 30; i++)); do exp+=(0xff); done
  exp+=(0x7f)
  for ((bit = 254; bit >= 0; bit--)); do
    __crypto_fe_sq result result
    if (( (exp[bit/8] >> (bit % 8)) & 1 )); then
      __crypto_fe_mul result result _fi_a
    fi
  done
  _fi_o=("${result[@]}")
}

__crypto_x25519() { # SCALAR U OUT
  local -n _x_k=$1 _x_u=$2 _x_out=$3
  local -a k=("${_x_k[@]}")
  k[0]=$(( k[0] & 248 ))
  k[31]=$(( (k[31] & 127) | 64 ))

  local -a x1 u
  u=("${_x_u[@]}")
  u[31]=$(( u[31] & 127 ))
  __crypto_fe_from_bytes u x1

  local -a x2=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  local -a z2=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  local -a x3
  local -a z3=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  x2[0]=1
  x3=("${x1[@]}")
  z3[0]=1

  local swap=0 t bit
  local -a a aa b bb e c d da cb t1 t2
  local -a a24=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  a24[0]=121665

  for ((t = 254; t >= 0; t--)); do
    bit=$(( (k[t/8] >> (t % 8)) & 1 ))
    swap=$((swap ^ bit))
    __crypto_fe_cswap "$swap" x2 x3
    __crypto_fe_cswap "$swap" z2 z3
    swap=$bit

    __crypto_fe_add a x2 z2
    __crypto_fe_sq aa a
    __crypto_fe_sub b x2 z2
    __crypto_fe_sq bb b
    __crypto_fe_sub e aa bb
    __crypto_fe_add c x3 z3
    __crypto_fe_sub d x3 z3
    __crypto_fe_mul da d a
    __crypto_fe_mul cb c b

    __crypto_fe_add t1 da cb
    __crypto_fe_sq x3 t1
    __crypto_fe_sub t2 da cb
    __crypto_fe_sq t2 t2
    __crypto_fe_mul z3 x1 t2

    __crypto_fe_mul x2 aa bb
    __crypto_fe_mul t1 a24 e
    __crypto_fe_add t2 aa t1
    __crypto_fe_mul z2 e t2
  done

  __crypto_fe_cswap "$swap" x2 x3
  __crypto_fe_cswap "$swap" z2 z3

  local -a zi res
  __crypto_fe_inv zi z2
  __crypto_fe_mul res x2 zi
  __crypto_fe_to_bytes res _x_out
}
