# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See _state.  zsh: __crypto_hash_state_text is the default's (shlibs.base); the loader puts the
# words into the caller's array instead, and checks the text inline (a zsh function call costs about
# 14 us, a third of the loader).
shlibs.base

# __crypto_hash_state_zload STATEVAR WORDS BLOCK   the state's words into the caller's _s_v, indexed
# from 1 (the callers set ksh_arrays after it), after the checks of __crypto_hash_state_load;
# status 2 otherwise.
__crypto_hash_state_zload() {
  setopt localoptions noksharrays noshwordsplit
  local _s_t=${(P)1-}
  case $_s_t in ''|*[!0123456789\ ]*|' '*|*' '|*'  '*) return 2 ;; esac
  case " $_s_t" in *' 0'[0123456789]*) return 2 ;; esac
  _s_v=(${=_s_t})
  (( ${#_s_v} > $2 && ${#_s_v} <= $2 + $3 && ${#_s_v} - $2 - 1 == _s_v[$2 + 1] % $3 )) || return 2
}
