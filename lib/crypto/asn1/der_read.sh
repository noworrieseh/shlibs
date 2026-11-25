
# See der_read.  sh (dash): the byte array is a data.array.* proxy; read it in place.  The output
# variables are assigned only after the whole element has been checked, so a failure leaves them
# unchanged.
shlibs.import data.array.get

# crypto.asn1.der_read ARRAY POS TAGVAR OFFVAR LENVAR NEXTVAR   read the DER element (tag, length,
# contents) that starts at offset POS of the byte array ARRAY: its tag byte in TAGVAR, the offset of
# its contents in OFFVAR, their length in LENVAR, and the offset just past it in NEXTVAR.  Definite
# lengths of up to four bytes in their shortest form (DER), single-byte tags (low tag numbers).
# Status 0; 1 when no valid element starts at POS (past the end, a long or non-minimal length, a
# length beyond the array), the variables then unchanged; 2 for not six arguments, a bad name or POS.
__crypto_asn1_der_read() { # ARRAY POS TAG CONTENT_OFFSET LENGTH NEXT
  [ $# -eq 6 ] || return 2
  shlibs.isvarname "$1" "$3" "$4" "$5" "$6" || return 2
  case $2 in ''|*[!0-9]*) return 2 ;; esac
  local __dr_name=$1 __dr_pos=$2 __dr_n __dr_first __dr_count __dr_v __dr_i __dr_tag __dr_tmp
  eval "__dr_n=\${${__dr_name}__a_n:-}"
  [ -n "$__dr_n" ] || return 1
  [ "$__dr_pos" -lt "$__dr_n" ] || return 1
  data.array.get "$__dr_name" "$__dr_pos" __dr_first || return 1
  __dr_tag=$__dr_first
  [ $((__dr_first & 31)) -ne 31 ] || return 1
  __dr_pos=$((__dr_pos + 1))
  [ "$__dr_pos" -lt "$__dr_n" ] || return 1
  data.array.get "$__dr_name" "$__dr_pos" __dr_first || return 1
  __dr_pos=$((__dr_pos + 1))
  if [ "$__dr_first" -lt 128 ]; then
    __dr_v=$__dr_first
  else
    __dr_count=$((__dr_first & 127))
    [ "$__dr_count" -gt 0 ] && [ "$__dr_count" -le 4 ] || return 1
    [ $((__dr_pos + __dr_count)) -le "$__dr_n" ] || return 1
    data.array.get "$__dr_name" "$__dr_pos" __dr_tmp || return 1
    [ "$__dr_tmp" -ne 0 ] || return 1
    __dr_v=0; __dr_i=0
    while [ "$__dr_i" -lt "$__dr_count" ]; do
      data.array.get "$__dr_name" $((__dr_pos + __dr_i)) __dr_tmp || return 1
      __dr_v=$((__dr_v * 256 + __dr_tmp))
      __dr_i=$((__dr_i + 1))
    done
    [ "$__dr_v" -ge 128 ] || return 1
    __dr_pos=$((__dr_pos + __dr_count))
  fi
  [ $((__dr_pos + __dr_v)) -le "$__dr_n" ] || return 1
  eval "$3=\$__dr_tag $4=\$__dr_pos $5=\$__dr_v $6=\$((__dr_pos + __dr_v))"
}
