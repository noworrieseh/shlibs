
# See verify.  zsh: verify.bash itself, sourced, and then each of its functions rewritten for zsh
# from the text zsh made of it (${functions[NAME]}: zsh parses all of verify.bash, and prints each
# function back in one canonical layout).  So there is one implementation to maintain, verify.bash;
# this file only adapts it, when it is loaded (about 0.1 s).  What the rewrite does, for every
# __crypto_x509_* function (__crypto_x509_zport):
#
#   - namerefs: zsh 5.9 has none.  "local -n NAME=$K" becomes a local copy of the caller's variable
#     named by $K (an array when that variable is one, or, when it does not exist yet, when the body
#     uses NAME with a subscript or assigns it a list; else a scalar),
#     and the body is wrapped in "{ ... } always { ... }", whose always block writes each copy back
#     to the caller's variable (with ${(PA)NAME::=...}: set -A would take a first element "-1" for an
#     option) when it differs from it (or the caller's variable does not exist), on
#     every way out of the function, returns included.  A "$K" the body passes on to another
#     function becomes the copy's name, so that the callee sees and changes the copy, as it would
#     the one variable a nameref makes of them.  Writing back only what changed keeps an
#     input that is also the output (OUT naming an input) right.  It costs a copy per call, which is
#     small next to the arithmetic.
#   - bash-style semantics: localoptions with ksh_arrays (0-based arrays), sh_word_split (unquoted
#     expansions split, as in bash: the code relies on it), c_precedences (C's operator precedence;
#     zsh's own binds << >> & ^ | tighter than * and +), typeset_silent (a second "local x" in one
#     function would print x), bash_rematch, and no_equals (no =cmd expansion).
#   - syntax zsh does not share: ${!NAME} becomes ${(P)NAME}, ${NAME,,} ${(L)NAME}, read -a read -A,
#     an octal escape for printf %b "\\NNN" "\\0NNN" (zsh's %b reads octal only with the leading 0),
#     and a substring offset or length that starts with a letter (${s:i:1}, ${a[@]:off:len}) gets a
#     space before it, without which zsh would read ":i" as a history modifier.
#   - ${x//#/y} (replace each #) becomes ${x//\#/y}: in zsh a leading # anchors the pattern.
#   - an assignment as the middle operand of ?: ("c ? x = 1 : 1") gets parentheses, which zsh's
#     arithmetic needs there.
#   - "((NAME))", the evaluation of a generated expression (or a plain test of a number), becomes
#     "__crypto_x509_zeval NAME": the expressions can have thousands of comma operands, and zsh
#     evaluates only about 100 in one list ("stack overflow"), so zeval groups them in nested
#     parentheses of 30, each of which zsh counts afresh (__crypto_x509_zgroup), once per
#     expression (cached by its text), and then evaluates them.  The values are unchanged.
#     "((NAME, 1))" becomes "{ __crypto_x509_zeval NAME; : ; }", and any other "((NAME," becomes
#     "((0+NAME,": zsh evaluates a bare expression variable that is not the last operand of a comma
#     only after the rest of the command (see lib/crypto/DESIGN.md, "zsh").
#   - the limb variables of the generated arithmetic ("local ${__CRYPTO_X509_EC_VARS[@]}", the RSA
#     ones) are "local -i", which zsh keeps as integers.

. "${SHLIBS_LIB}/crypto/x509/verify.bash"
zmodload -F zsh/datetime p:EPOCHSECONDS 2>/dev/null

# __crypto_x509_zgroup EXPR   EXPR (a comma list of arithmetic operands, commas inside parentheses
# allowed) in REPLY, grouped so that no list has more than 30 operands: (op,...,op),(op,...),...,
# nested as deep as needed.  zsh's room is shared by the lists open at one time, so 30 leaves room
# for three levels (27000 operands).  A bare variable name that is not the last operand of its list gets
# "0+" (evaluated in place).  The value of the whole is still the value of its last operand.
__crypto_x509_zgroup() {
  setopt localoptions noksharrays extendedglob
  local -a _zg_p=("${(@s:,:)1}") _zg_o _zg_g
  local _zg_s _zg_cur= _zg_l _zg_r
  local -i _zg_d=0 _zg_i
  # pieces between commas, joined back while a parenthesis is open: the top-level operands
  for _zg_s in "${_zg_p[@]}"; do
    if ((_zg_d)); then _zg_cur+=",$_zg_s"; else _zg_cur=$_zg_s; fi
    _zg_l=${_zg_s//[^\(]/} _zg_r=${_zg_s//[^\)]/}
    _zg_d=$(( _zg_d + ${#_zg_l} - ${#_zg_r} ))
    ((_zg_d)) || _zg_o+=("$_zg_cur")
  done
  ((_zg_d == 0)) || { REPLY=$1; return 1; }       # unbalanced: leave it alone
  # 0+ for a bare name that is not last
  for ((_zg_i = 1; _zg_i < ${#_zg_o}; _zg_i++)); do
    [[ ${_zg_o[_zg_i]} == [A-Za-z_][A-Za-z0-9_]# ]] && _zg_o[_zg_i]="0+${_zg_o[_zg_i]}"
  done
  while (( ${#_zg_o} > 30 )); do
    _zg_g=()
    for ((_zg_i = 1; _zg_i <= ${#_zg_o}; _zg_i += 30)); do _zg_g+=("(${(j:,:)_zg_o[_zg_i,_zg_i+29]})"); done
    _zg_o=("${_zg_g[@]}")
  done
  REPLY=${(j:,:)_zg_o}
}

# __crypto_x509_zeval NAME   what ((NAME)) is in bash, for an expression variable NAME: the expression
# grouped by __crypto_x509_zgroup the first time it is seen (kept in __CRYPTO_X509_ZG, keyed by its
# text), then evaluated.  The status is that of ((NAME)).
typeset -gA __CRYPTO_X509_ZG=()
__crypto_x509_zeval() {
  local _ze_e=${(P)1} _ze_g REPLY
  if [[ $_ze_e != *,* ]]; then (( _ze_e )); return; fi
  _ze_g=${__CRYPTO_X509_ZG[$_ze_e]-}
  if [[ -z $_ze_g ]]; then
    __crypto_x509_zgroup "$_ze_e"; _ze_g=$REPLY; __CRYPTO_X509_ZG[$_ze_e]=$REPLY
  fi
  (( _ze_g ))
}

# __crypto_x509_zport NAME   rewrite the function NAME, read from verify.bash, for zsh (see the top)
__crypto_x509_zport() {
  setopt localoptions noksharrays extendedglob
  local _zp_b=${functions[$1]} _zp_l _zp_w _zp_a _zp_k _zp_t _zp_pre= _zp_post= _zp_body=
  local -a _zp_lines=("${(@f)_zp_b}")
  local -i _zp_nr=0 _zp_j
  local -a _zp_pass
  for _zp_l in "${_zp_lines[@]}"; do
    if [[ $_zp_l == [[:space:]]#local\ -n\ * ]]; then
      for _zp_w in ${(z)_zp_l#*local -n }; do
        _zp_a=${_zp_w%%=*} _zp_k=${_zp_w#*=}
        [[ $_zp_a == [A-Za-z_][A-Za-z0-9_]# && $_zp_k == \$[0-9]## ]] || { print -u2 "crypto.x509: cannot port $1: $_zp_w"; return 1; }
        _zp_nr+=1
        _zp_pass+=("\"$_zp_k\"" "$_zp_a")
        _zp_body+="local __zr$_zp_a=$_zp_k"$'\n'
        # an array when the caller's variable is one (or, for a variable that does not exist yet,
        # when the body subscripts NAME or assigns it a list); written back by its type at the end
        _zp_t=0
        [[ $_zp_b == *[^A-Za-z0-9_]$_zp_a\[* || $_zp_b == *[^A-Za-z0-9_]$_zp_a(+|)=\(* ]] && _zp_t=1
        _zp_body+="if [[ -n \$__zr$_zp_a ]] && { [[ \${(Pt)__zr$_zp_a} == *array* ]] || { (( $_zp_t )) && (( ! \${+parameters[\$__zr$_zp_a]} )); }; }; then local -a $_zp_a; $_zp_a=(\"\${(@P)\${:-\${__zr$_zp_a}[@]}}\"); else local $_zp_a=\${__zr$_zp_a:+\${(P)__zr$_zp_a-}}; fi"$'\n'
        _zp_post+="if [[ -z \${__zr$_zp_a-} ]]; then :; elif [[ \${(t)$_zp_a} == array* ]]; then { (( \${+parameters[\$__zr$_zp_a]} )) && (( \${#${_zp_a}[@]} == \${(P)#\${:-\${__zr$_zp_a}[@]}} )) && [[ \${(pj:\\0:)${_zp_a}[@]} == \${(pj:\\0:)\${(@P)\${:-\${__zr$_zp_a}[@]}}} ]]; } || : \${(PA)__zr$_zp_a::=\"\${${_zp_a}[@]}\"}; else { (( \${+parameters[\$__zr$_zp_a]} )) && [[ \${(P)__zr$_zp_a} == \"\$$_zp_a\" ]]; } || : \${(P)__zr$_zp_a::=\$$_zp_a}; fi"$'\n'
      done
    else
      _zp_body+=$_zp_l$'\n'
    fi
  done
  # "$K" passed on to another function is the nameref's variable itself, the local copy here: with a
  # real nameref both are one variable, and the callee must see and change the copy
  for ((_zp_j = 1; _zp_j < ${#_zp_pass}; _zp_j += 2)); do
    _zp_body=${_zp_body//$_zp_pass[_zp_j]/$_zp_pass[_zp_j+1]}
  done
  # syntax zsh does not share with bash (the patterns use [x] for a literal x)
  local _zp_p1='(#b)[$][{]!([A-Za-z_0-9]##)[}]'                                 # ${!NAME}, ${!4}
  local _zp_p2='(#b)[$][{]([A-Za-z_0-9]##),,[}]'                                 # ${NAME,,}
  local _zp_p3='(#b)([$][{][A-Za-z_0-9]##([[][@*][]]|)):([A-Za-z_(])'            # ${NAME:off
  local _zp_p4='(#b)([$][{][A-Za-z_0-9]##([[][@*][]]|): #[^:}$]##):([A-Za-z_(])'  # ${NAME:off:len
  local _zp_p5='(#b)[(][(]([A-Za-z_][A-Za-z0-9_]#),'                             # ((NAME,
  local _zp_p7='(#b)[(][(]([A-Za-z_][A-Za-z0-9_]#), 1[)][)]'                       # ((NAME, 1))
  local _zp_p8='(#b)[(][(]([A-Za-z_][A-Za-z0-9_]#)[)][)]'                          # ((NAME))
  local _zp_p6='(#b)[?] ([A-Za-z_][A-Za-z0-9_]#) = ([^:,()]##) :'                 # c ? x = v : w
  _zp_body=${_zp_body//${~_zp_p1}/'${(P)'$match[1]'}'}
  _zp_body=${_zp_body//${~_zp_p2}/'${(L)'$match[1]'}'}
  _zp_body=${_zp_body//${~_zp_p3}/$match[1]': '$match[3]}
  _zp_body=${_zp_body//${~_zp_p4}/$match[1]': '$match[3]}
  _zp_body=${_zp_body//${~_zp_p7}/'{ __crypto_x509_zeval '$match[1]'; : ; }'}
  _zp_body=${_zp_body//${~_zp_p8}/'__crypto_x509_zeval '$match[1]}
  _zp_body=${_zp_body//${~_zp_p5}/'((0+'$match[1],}
  _zp_body=${_zp_body//${~_zp_p6}/'? ('$match[1]' = '$match[2]') :'}
  local _zp_q1='//#/' _zp_q2='//\#/'                        # ${x//#/y}: a leading # anchors in zsh
  _zp_body=${_zp_body//$_zp_q1/$_zp_q2}
  _zp_body=${_zp_body//'read -r -a '/'read -r -A '}
  _zp_body=${_zp_body//'$oct"'/'0$oct"'}                # printf %b "\\$oct": zsh reads octal only as \0NNN
  _zp_body=${_zp_body//'local "${__CRYPTO_X509_EC_VARS[@]}"'/'local -i "${__CRYPTO_X509_EC_VARS[@]}"'}
  _zp_body=${_zp_body//'local "${_bp_vars[@]}" _u _c'/'local -i "${_bp_vars[@]}" _u _c'}
  _zp_pre='setopt localoptions ksharrays shwordsplit cprecedences typesetsilent bashrematch noequals'$'\n'
  if ((_zp_nr)); then
    functions[$1]="$_zp_pre{"$'\n'"$_zp_body"$'\n'"} always {"$'\n'"$_zp_post}"
  else
    functions[$1]="$_zp_pre$_zp_body"
  fi
}

() {
  local f
  for f in ${(k)functions[(I)__crypto_x509_*]}; do
    [[ $f == __crypto_x509_z(group|port|eval) ]] && continue
    __crypto_x509_zport "$f" || return 1
  done
}
