
# Internal (bash 4.3+): the byte-array helpers of bashcurl's bash_data.sh, kept native for the
# crypto, x509 and tls modules, whose hot loops would be slowed down by the portable lib/bytes
# (validation on every call).  Byte arrays are bash arrays of 0-255; OUT arguments are namerefs.
# crypto.util itself (__crypto_util) only reports that the helpers are loaded.

# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/util"; return; fi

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

__crypto_hex2b() { # HEX OUT
  local hex=$1
  local -n _hx_out=$2
  _hx_out=()
  local i
  hex=${hex//[[:space:]]/}
  hex=${hex,,}
  if (( ${#hex} % 2 != 0 )) || [[ $hex == *[!0-9a-f]* ]]; then
    return 1
  fi
  for ((i = 0; i < ${#hex}; i += 2)); do
    _hx_out+=("$((16#${hex:i:2}))")
  done
}

__crypto_b2hex() { # ARR [OUT]
  local -n _bh_in=$1
  local _bh_s= _bh_b _bh_h
  for _bh_b in "${_bh_in[@]}"; do
    printf -v _bh_h '%02x' "$((_bh_b & 255))"
    _bh_s+=$_bh_h
  done
  __crypto_emit "$_bh_s" "${2:-}"
}

__crypto_b2esc() { # ARR [OUT]
  local -n _be_in=$1
  local _be_s= _be_b _be_h
  for _be_b in "${_be_in[@]}"; do
    printf -v _be_h '\\x%02x' "$((_be_b & 255))"
    _be_s+=$_be_h
  done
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
