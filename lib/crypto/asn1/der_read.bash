# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See der_read.  bash 4.3+: namerefs for the array and the four outputs.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

__crypto_asn1_der_read() { # ARRAY POS TAG OFF LEN NEXT
  (($# == 6)) || return 2
  shlibs.isvarname "${1}" "${3}" "${4}" "${5}" "${6}" || return 2
  local -n _dr_a=$1 _dr_tag=$3 _dr_off=$4 _dr_len=$5 _dr_next=$6
  local p=$2 first count v i tagv
  [[ -n $p && $p != *[!0-9]* ]] || return 2
  ((p>=0 && p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; tagv=$first; (( (first&31) != 31 )) || return 1; p=$((p+1))
  ((p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; p=$((p+1))
  if ((first<128)); then v=$first
  else
    count=$((first&127)); ((count>0 && count<=4 && p+count<=${#_dr_a[@]})) || return 1
    (( _dr_a[p] != 0 )) || return 1
    v=0; for ((i=0;i<count;i++)); do v=$((v*256+_dr_a[p+i])); done
    ((v>=128)) || return 1
    p=$((p+count))
  fi
  ((p+v<=${#_dr_a[@]})) || return 1
  _dr_tag=$tagv; _dr_off=$p; _dr_len=$v; _dr_next=$((p+v))
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util
fi
if shlibs.bashbefore 4 3; then

# crypto.asn1.der_read ARRAY POS TAGVAR OFFVAR LENVAR NEXTVAR   read the DER element (tag, length,
# contents) that starts at offset POS of the byte array ARRAY: its tag byte in TAGVAR, the offset of
# its contents in OFFVAR, their length in LENVAR, and the offset just past it in NEXTVAR.  Definite
# lengths of up to four bytes in their shortest form (DER), single-byte tags (low tag numbers).
# Status 0; 1 when no valid element starts at POS (past the end, a long or non-minimal length, a
# length beyond the array), the variables then unchanged; 2 for not six arguments, a bad name or POS.
#
# bash 3.2 to 4.2: a native array or a data.array.* proxy, read into a native copy.
__crypto_asn1_der_read() { # ARRAY POS TAG CONTENT_OFFSET LENGTH NEXT
  [ $# -eq 6 ] || return 2
  shlibs.isvarname "$1" "$3" "$4" "$5" "$6" || return 2
  case $2 in ''|*[!0-9]*) return 2 ;; esac
  local -a _dr_a
  __crypto_na_in "$1" _dr_a
  local p=$2 first count v i tagv
  ((p>=0 && p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; tagv=$first; (( (first&31) != 31 )) || return 1; p=$((p+1))
  ((p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; p=$((p+1))
  if ((first<128)); then v=$first
  else
    count=$((first&127)); ((count>0 && count<=4 && p+count<=${#_dr_a[@]})) || return 1
    (( _dr_a[p] != 0 )) || return 1
    v=0; for ((i=0;i<count;i++)); do v=$((v*256+_dr_a[p+i])); done
    ((v>=128)) || return 1
    p=$((p+count))
  fi
  ((p+v<=${#_dr_a[@]})) || return 1
  eval "$3=\$tagv $4=\$p $5=\$v $6=\$((p+v))"
}
fi
