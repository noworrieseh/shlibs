
# See der_read.  bash 4.3+: namerefs for the array and the four outputs.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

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
