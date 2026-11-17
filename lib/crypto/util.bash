
# Internal (bash 4.3+): the byte-array helpers of bashcurl's bash_data.sh, kept native for the
# crypto, x509 and tls modules, whose hot loops would be slowed down by the portable lib/data/bytes
# (validation on every call).  Byte arrays are bash arrays of 0-255; OUT arguments are namerefs.
# crypto.util itself (__crypto_util) only reports that the helpers are loaded.

# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/util"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__crypto_emit() { # VALUE [OUT] [binary]
  if [[ -n ${2:-} ]]; then
    printf -v "$2" '%s' "$1"
  elif [[ ${3:-} == binary ]]; then
    printf '%b' "$1"
  else
    printf '%s' "$1"
  fi
}

__crypto_mktemp() { # PREFIX [OUT] [DIRECTORY]
  [[ $# -ge 1 && -n $1 && $1 != */* ]] || return 2
  local prefix=$1 outvar=${2:-} dir=${3:-${TMPDIR:-/tmp}} old_umask candidate attempt
  local had_noclobber=0 created=0
  old_umask=$(umask) || return 1
  [[ $- == *C* ]] && had_noclobber=1
  [[ $dir == / ]] && dir=
  umask 077 || return 1
  set -o noclobber
  for ((attempt = 0; attempt < 128; attempt++)); do
    candidate="${dir%/}/${prefix}.${BASHPID:-$$}.${RANDOM}.${RANDOM}"
    if : >"$candidate" 2>/dev/null; then
      created=1
      break
    fi
  done
  (( had_noclobber )) || set +o noclobber
  umask "$old_umask" || { (( created )) && rm -f "$candidate"; return 1; }
  (( created )) || return 1
  if ! __crypto_emit "$candidate" "$outvar"; then
    rm -f "$candidate"
    return 1
  fi
}

# Eight bytes (sixteen digits, one 64-bit number) per step.  The text is first cut into 256-digit
# pieces, because taking a substring far into a long string gets slower with its length.
__crypto_hex2b() { # HEX OUT
  local _hx_hex=${1//[[:space:]]/} _hx_c
  local -n _hx_out=$2
  local -i _hx_i _hx_j _hx_n=${#_hx_hex} _hx_m _hx_v
  _hx_out=()
  if (( _hx_n & 1 )) || [[ $_hx_hex == *[!0-9a-fA-F]* ]]; then
    return 1
  fi
  for ((_hx_i = 0; _hx_i < _hx_n; _hx_i += 256)); do
    _hx_c=${_hx_hex:_hx_i:256} _hx_m=${#_hx_c}
    for ((_hx_j = 0; _hx_j + 16 <= _hx_m; _hx_j += 16)); do
      _hx_v=16#${_hx_c:_hx_j:16}
      _hx_out+=("$((_hx_v >> 56 & 255))" "$((_hx_v >> 48 & 255))" "$((_hx_v >> 40 & 255))" "$((_hx_v >> 32 & 255))"
                "$((_hx_v >> 24 & 255))" "$((_hx_v >> 16 & 255))" "$((_hx_v >> 8 & 255))" "$((_hx_v & 255))")
    done
    for ((; _hx_j < _hx_m; _hx_j += 2)); do _hx_out+=("$((16#${_hx_c:_hx_j:2}))"); done
  done
}

# __crypto_b2fmt ARR FORMAT WIDTH OUTVAR   every byte through one printf FORMAT (WIDTH characters
# each).  One printf call formats the whole array; if the result is not WIDTH characters per byte,
# some element was outside 0-255, and the bytes are redone one at a time, masked (as before).
__crypto_b2fmt() {
  local -n _bf_in=$1 _bf_s=$4
  local _bf_b _bf_h
  _bf_s=
  (( ${#_bf_in[@]} )) || return 0
  printf -v _bf_s "$2" "${_bf_in[@]}"
  (( ${#_bf_s} == $3 * ${#_bf_in[@]} )) && return 0
  _bf_s=
  for _bf_b in "${_bf_in[@]}"; do
    printf -v _bf_h "$2" "$((_bf_b & 255))"
    _bf_s+=$_bf_h
  done
}

__crypto_b2hex() { # ARR [OUT]
  local _bh_s
  __crypto_b2fmt "$1" '%02x' 2 _bh_s
  __crypto_emit "$_bh_s" "${2:-}"
}

__crypto_b2esc() { # ARR [OUT]
  local _be_s
  __crypto_b2fmt "$1" '\\x%02x' 4 _be_s
  __crypto_emit "$_be_s" "${2:-}"
}

__crypto_writeb() { # ARR [OUT]; OUT receives \xHH text
  local -n _wb_in=$1
  local _wb_esc
  __crypto_b2esc _wb_in _wb_esc
  __crypto_emit "$_wb_esc" "${2:-}" binary
}

__crypto_file2b() { # FILE OUT
  local _ftb_file=$1
  local -n _fb_out=$2
  local LC_ALL=C
  local _ftb_fd _ftb_chunk _ftb_ch _ftb_code _ftb_i
  local -a _ftb_bytes=()

  [[ -r $_ftb_file ]] || return 1
  exec {_ftb_fd}<"$_ftb_file" || return 1

  while IFS= read -r -d '' -u "$_ftb_fd" _ftb_chunk; do
    for ((_ftb_i = 0; _ftb_i < ${#_ftb_chunk}; _ftb_i++)); do
      _ftb_ch=${_ftb_chunk:_ftb_i:1}
      printf -v _ftb_code '%d' "'$_ftb_ch"
      _ftb_bytes+=("$_ftb_code")
    done
    _ftb_bytes+=(0)
  done

  for ((_ftb_i = 0; _ftb_i < ${#_ftb_chunk}; _ftb_i++)); do
    _ftb_ch=${_ftb_chunk:_ftb_i:1}
    printf -v _ftb_code '%d' "'$_ftb_ch"
    _ftb_bytes+=("$_ftb_code")
  done

  exec {_ftb_fd}<&-
  _fb_out=("${_ftb_bytes[@]}")
}

__crypto_randhex() { # NBYTES [OUT]
  local _rh_n=$1
  local LC_ALL=C
  local _rh_fd _rh_chunk _rh_ch _rh_hex _rh_i
  local _rh_count=0
  local _rh_s=

  exec {_rh_fd}</dev/urandom || return 1

  while (( _rh_count < _rh_n )); do
    IFS= read -r -d '' -u "$_rh_fd" _rh_chunk || break
    for ((_rh_i = 0; _rh_i < ${#_rh_chunk} && _rh_count < _rh_n; _rh_i++)); do
      _rh_ch=${_rh_chunk:_rh_i:1}
      printf -v _rh_hex '%02x' "'$_rh_ch"
      _rh_s+=$_rh_hex
      _rh_count=$((_rh_count + 1))
    done
    if (( _rh_count < _rh_n )); then
      _rh_s+=00
      _rh_count=$((_rh_count + 1))
    fi
  done

  exec {_rh_fd}<&-
  (( _rh_count == _rh_n )) || return 1
  __crypto_emit "$_rh_s" "${2:-}"
}

__crypto_zero() { # LEN OUT
  local _zb_n=$1
  local -n _zb_out=$2
  local _zb_i
  _zb_out=()
  for ((_zb_i = 0; _zb_i < _zb_n; _zb_i++)); do _zb_out+=(0); done
}

__crypto_xor() { # A B OUT
  local -n _xb_a=$1 _xb_b=$2 _xb_o=$3
  local _xb_i _xb_n=${#_xb_a[@]}
  _xb_o=()
  if (( _xb_n != ${#_xb_b[@]} )); then
    return 1
  fi
  for ((_xb_i = 0; _xb_i < _xb_n; _xb_i++)); do
    _xb_o+=("$(( (_xb_a[_xb_i] ^ _xb_b[_xb_i]) & 255 ))")
  done
}

__crypto_eq() { # A B [OUT]
  local -n _eq_a=$1 _eq_b=$2
  local _eq_i _eq_diff=0 _eq_ok _eq_out_name=${3:-}
  if (( ${#_eq_a[@]} != ${#_eq_b[@]} )); then
    [[ -n $_eq_out_name ]] && __crypto_emit 0 "$_eq_out_name"
    return 1
  fi
  for ((_eq_i = 0; _eq_i < ${#_eq_a[@]}; _eq_i++)); do
    _eq_diff=$(( _eq_diff | (_eq_a[_eq_i] ^ _eq_b[_eq_i]) ))
  done
  _eq_ok=$(( _eq_diff == 0 ))
  [[ -n $_eq_out_name ]] && __crypto_emit "$_eq_ok" "$_eq_out_name"
  return $(( _eq_diff != 0 ))
}

__crypto_util() { return 0; }
