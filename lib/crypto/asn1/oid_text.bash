# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See oid_text.  bash 4.3+: namerefs for the array and the output.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

__crypto_asn1_oid_text() { # ARRAY OFF LEN OUT
  (($# == 4)) || return 2
  shlibs.isvarname "${1}" "${4}" || return 2
  [[ -n $2 && -n $3 && $2$3 != *[!0-9]* ]] || return 2
  local -n _ot_a=$1 _ot_out=$4
  local pos=$2 end=$(( $2+$3 )) v n s
  (( $3>0 && end<=${#_ot_a[@]} )) || return 1
  s=
  while ((pos<end)); do
    n=0
    while :; do ((pos<end)) || return 1; v=${_ot_a[pos]}; pos=$((pos+1)); n=$((n*128+(v&127))); (( (v&128)==0 )) && break; done
    # the first sub-identifier holds the first two arcs: 40*X+Y
    if [[ -z $s ]]; then
      if ((n<40)); then s="0.$n"; elif ((n<80)); then s="1.$((n-40))"; else s="2.$((n-80))"; fi
      continue
    fi
    s+=".$n"
  done
  _ot_out=$s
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

# crypto.asn1.oid_text ARRAY OFF LEN OUTVAR   the contents of a DER OBJECT IDENTIFIER (LEN bytes at
# offset OFF of the byte array ARRAY, as crypto.asn1.der_read gives them) in dotted form, such as
# 1.2.840.10045.4.3.2, in OUTVAR.  Status 0; 1 when the bytes are not a valid OID (empty, past the
# end of the array, a last sub-identifier left open), OUTVAR then unchanged; 2 for not four
# arguments, a bad name, OFF or LEN.
#
# bash 3.2 to 4.2: a native array or a data.array.* proxy, read into a native copy.
__crypto_asn1_oid_text() { # ARRAY OFF LEN OUT
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$4" || return 2
  case $2 in ''|*[!0-9]*) return 2 ;; esac
  case $3 in ''|*[!0-9]*) return 2 ;; esac
  local -a _ot_a
  __crypto_na_in "$1" _ot_a
  local pos=$2 end=$(( $2+$3 )) v n s
  (( $3>0 && end<=${#_ot_a[@]} )) || return 1
  s=
  while ((pos<end)); do
    n=0
    while :; do ((pos<end)) || return 1; v=${_ot_a[pos]}; pos=$((pos+1)); n=$((n*128+(v&127))); (( (v&128)==0 )) && break; done
    # the first sub-identifier holds the first two arcs: 40*X+Y
    if [[ -z $s ]]; then
      if ((n<40)); then s="0.$n"; elif ((n<80)); then s="1.$((n-40))"; else s="2.$((n-80))"; fi
      continue
    fi
    s="$s.$n"
  done
  eval "$4=\$s"
}
fi
