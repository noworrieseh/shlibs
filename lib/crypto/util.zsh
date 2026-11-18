
# Internal (zsh): __crypto_zchunk, for the generated arithmetic of the zsh crypto modules.  There is
# no util.bash: bash needs no helper here (the byte helpers that were there are the general
# data.bytes functions), so bash runs the default, which has nothing.  sha256, sha384, x25519 and
# gcmseal import crypto.util in their .bash files, which their .zsh files source.

# __crypto_zchunk EXPR PREFIX   make the long comma expression EXPR something zsh can evaluate.
# zsh's arithmetic has room for about 100 operands of a comma list in one expression ("stack
# overflow" beyond), but an expression variable it evaluates inside another gets its own room.  So
# EXPR is cut at its commas (the generated expressions have none inside parentheses) into pieces of
# 64 operands, kept in the globals PREFIX_1, PREFIX_2 ..., and REPLY gets "0+PREFIX_1,...,PREFIX_n":
# "0+", because zsh evaluates a bare expression variable that is not the last operand of a comma
# only after the rest of the command.  EXPR should end in ",1" (the value of the whole).
__crypto_zchunk() {
  setopt localoptions noksharrays
  local -a _zc_p=("${(@s:,:)1}")
  local _zc_top= _zc_n
  local -i _zc_i _zc_k=0
  for ((_zc_i = 1; _zc_i <= ${#_zc_p}; _zc_i += 64)); do
    _zc_n=$2_$((++_zc_k))
    typeset -g "$_zc_n=${(j:,:)_zc_p[_zc_i,_zc_i+63]}"
    _zc_top+=",0+$_zc_n"
  done
  _zc_top=${_zc_top#,}
  REPLY=${_zc_top%0+$_zc_n}$_zc_n
}

__crypto_util() { return 0; }
