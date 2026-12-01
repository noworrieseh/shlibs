
# See _state.  zsh: the words into the caller's array, indexed from 1 (the callers set ksh_arrays
# after it).

# __crypto_hash_sha1_zload STATEVAR   (update, final) the state's words into the caller's _s_v, after
# the default's checks (only digits and single spaces, no leading zeros, six to 69 words, a carry of
# TOTAL mod 64 bytes); status 2 otherwise.  Indexes from 1 (the callers set ksharrays after it).
__crypto_hash_sha1_zload() {
  setopt localoptions noksharrays
  local _s_t=${(P)1-}
  case $_s_t in ''|*[!0123456789\ ]*|' '*|*' '|*'  '*) return 2 ;; esac
  case " $_s_t" in *' 0'[0123456789]*) return 2 ;; esac
  _s_v=(${=_s_t})
  (( ${#_s_v} >= 6 && ${#_s_v} <= 69 && ${#_s_v} - 6 == _s_v[6] % 64 ))
}
