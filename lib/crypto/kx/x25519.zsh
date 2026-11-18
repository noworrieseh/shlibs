
# See x25519 for the contract.  zsh: the pure code of x25519.bash.  The generator of the field
# arithmetic (__crypto_kx_x25519_init, __crypto_kx_x25519_op: plain text substitution and
# arithmetic) is shared by sourcing x25519.bash and run with the options its expressions need;
# __crypto_kx_x25519 is written again for zsh:
#   - no namerefs: the scalar and the point are copied with ${(@P)NAME} before ksh_arrays is set,
#     the result assigned with set -A;
#   - ksh_arrays and c_precedences (0-based tables, C operator precedence in the expressions);
#   - the 190 limb and temporary variables are "local -i", so zsh keeps them as integers instead of
#     converting every limb to text and back between operations;
#   - the inversion chain runs each expression with zsh's repeat, not a counting loop;
#   - a ladder step (632 operands) is cut into pieces zsh can evaluate (__crypto_zchunk), and so is
#     every expression of the inversion chain.
. "${SHLIBS_LIB}/crypto/kx/x25519.bash"

functions[__crypto_kx_x25519_init_bash]=$functions[__crypto_kx_x25519_init]
__crypto_kx_x25519_init() {
  setopt localoptions ksharrays cprecedences
  local -i i
  local REPLY
  __crypto_kx_x25519_init_bash
  for i in 0 1; do
    __crypto_zchunk "${__CRYPTO_KX_X25519_STEP[i]}" __CRYPTO_KX_X25519_STEP$i
    __CRYPTO_KX_X25519_STEP[i]=$REPLY
  done
  for ((i = 0; i < ${#__CRYPTO_KX_X25519_INV[@]}; i++)); do
    __crypto_zchunk "${__CRYPTO_KX_X25519_INV[i]}" __CRYPTO_KX_X25519_INV$i
    __CRYPTO_KX_X25519_INV[i]=$REPLY
  done
}

__crypto_kx_x25519() { # SCALAR U OUT
  [[ $# -eq 3 ]] || return 2
  setopt localoptions noksharrays
  local -a _x_s=("${(@P)1}") _x_b=("${(@P)2}") _x_r
  setopt ksharrays cprecedences
  [[ -n ${__CRYPTO_KX_X25519_STEP[0]:-} ]] || __crypto_kx_x25519_init
  local -i "${__CRYPTO_KX_X25519_VARS[@]}"
  local -i _x_t _x_i _x_w
  local _x_e _x_e0=${__CRYPTO_KX_X25519_STEP[0]} _x_e1=${__CRYPTO_KX_X25519_STEP[1]}

  # the point's u coordinate, little-endian bytes -> limbs (bit 255 is ignored; a value >= p needs
  # no reduction here).  Limb i starts at bit ceil(25.5*i); four bytes always cover it.
  ((_u0=(_x_b[0]|_x_b[1]<<8|_x_b[2]<<16|_x_b[3]<<24)&67108863,
    _u1=(_x_b[3]|_x_b[4]<<8|_x_b[5]<<16|_x_b[6]<<24)>>2&33554431,
    _u2=(_x_b[6]|_x_b[7]<<8|_x_b[8]<<16|_x_b[9]<<24)>>3&67108863,
    _u3=(_x_b[9]|_x_b[10]<<8|_x_b[11]<<16|_x_b[12]<<24)>>5&33554431,
    _u4=(_x_b[12]|_x_b[13]<<8|_x_b[14]<<16|_x_b[15]<<24)>>6&67108863,
    _u5=(_x_b[16]|_x_b[17]<<8|_x_b[18]<<16|_x_b[19]<<24)&33554431,
    _u6=(_x_b[19]|_x_b[20]<<8|_x_b[21]<<16|_x_b[22]<<24)>>1&67108863,
    _u7=(_x_b[22]|_x_b[23]<<8|_x_b[24]<<16|_x_b[25]<<24)>>3&33554431,
    _u8=(_x_b[25]|_x_b[26]<<8|_x_b[27]<<16|_x_b[28]<<24)>>4&67108863,
    _u9=(_x_b[28]|_x_b[29]<<8|_x_b[30]<<16|_x_b[31]<<24)>>6&33554431,
    _x_s[0]&=248, _x_s[31]=_x_s[31]&127|64, 1))

  # (x2:z2) = (1:0), (x3:z3) = (x1:1)
  ((_p0=1,_p1=_p2=_p3=_p4=_p5=_p6=_p7=_p8=_p9=0,
    _q0=_q1=_q2=_q3=_q4=_q5=_q6=_q7=_q8=_q9=0,
    _r0=_u0,_r1=_u1,_r2=_u2,_r3=_u3,_r4=_u4,_r5=_u5,_r6=_u6,_r7=_u7,_r8=_u8,_r9=_u9,
    _s0=1,_s1=_s2=_s3=_s4=_s5=_s6=_s7=_s8=_s9=0, 1))

  # The ladder (see x25519.bash): the step with the roles exchanged runs for a 1 bit.
  for ((_x_t = 254; _x_t >= 0; _x_t--)); do
    if ((_x_s[_x_t >> 3] >> (_x_t & 7) & 1)); then ((_x_e1)); else ((_x_e0)); fi
  done

  # _o = x2 / z2
  for ((_x_i = 0; _x_i < ${#__CRYPTO_KX_X25519_INV[@]}; _x_i++)); do
    _x_e=${__CRYPTO_KX_X25519_INV[_x_i]}
    repeat ${__CRYPTO_KX_X25519_INVN[_x_i]}; do ((_x_e)); done
  done

  # Reduce _o to its one representative in [0, p) (see x25519.bash).
  ((_x_t=19*_o9+16777216>>25,
    _x_t=_o0+_x_t>>26, _x_t=_o1+_x_t>>25, _x_t=_o2+_x_t>>26, _x_t=_o3+_x_t>>25, _x_t=_o4+_x_t>>26,
    _x_t=_o5+_x_t>>25, _x_t=_o6+_x_t>>26, _x_t=_o7+_x_t>>25, _x_t=_o8+_x_t>>26, _x_t=_o9+_x_t>>25,
    _o0+=19*_x_t,
    _o1+=_o0>>26, _o0&=67108863, _o2+=_o1>>25, _o1&=33554431, _o3+=_o2>>26, _o2&=67108863,
    _o4+=_o3>>25, _o3&=33554431, _o5+=_o4>>26, _o4&=67108863, _o6+=_o5>>25, _o5&=33554431,
    _o7+=_o6>>26, _o6&=67108863, _o8+=_o7>>25, _o7&=33554431, _o9+=_o8>>26, _o8&=67108863,
    _o9&=33554431, 1))

  # limbs -> four 64-bit words (bits shifted out at the top are meant to go) -> 32 bytes
  for _x_w in $((_o0 | _o1 << 26 | _o2 << 51)) $((_o2 >> 13 | _o3 << 13 | _o4 << 38)) \
              $((_o5 | _o6 << 25 | _o7 << 51)) $((_o7 >> 13 | _o8 << 12 | _o9 << 38)); do
    _x_r+=($((_x_w & 255)) $((_x_w >> 8 & 255)) $((_x_w >> 16 & 255)) $((_x_w >> 24 & 255))
           $((_x_w >> 32 & 255)) $((_x_w >> 40 & 255)) $((_x_w >> 48 & 255)) $((_x_w >> 56 & 255)))
  done
  set -A "$3" "${_x_r[@]}"
}
