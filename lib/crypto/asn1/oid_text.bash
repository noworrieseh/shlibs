
# See oid_text.  bash 4.3+: namerefs for the array and the output.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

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
