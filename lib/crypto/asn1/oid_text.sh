
# See oid_text.  sh (dash): the byte array is a data.array.* proxy; read it in place.  OUTVAR is
# assigned only once the whole OID has been decoded, so a failure leaves it unchanged.
shlibs.import data.array.get

# crypto.asn1.oid_text ARRAY OFF LEN OUTVAR   the contents of a DER OBJECT IDENTIFIER (LEN bytes at
# offset OFF of the byte array ARRAY, as crypto.asn1.der_read gives them) in dotted form, such as
# 1.2.840.10045.4.3.2, in OUTVAR.  Status 0; 1 when the bytes are not a valid OID (empty, past the
# end of the array, a last sub-identifier left open), OUTVAR then unchanged; 2 for not four
# arguments, a bad name, OFF or LEN.
__crypto_asn1_oid_text() { # ARRAY OFF LEN OUT
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$4" || return 2
  case $2 in ''|*[!0-9]*) return 2 ;; esac
  case $3 in ''|*[!0-9]*) return 2 ;; esac
  local __ot_name=$1 __ot_pos=$2 __ot_end=$(($2 + $3)) __ot_len=$3
  local __ot_n __ot_v __ot_num __ot_s= __ot_tmp
  eval "__ot_n=\${${__ot_name}__a_n:-}"
  [ -n "$__ot_n" ] || return 1
  [ "$__ot_len" -gt 0 ] && [ "$__ot_end" -le "$__ot_n" ] || return 1
  while [ "$__ot_pos" -lt "$__ot_end" ]; do
    __ot_num=0
    while :; do
      [ "$__ot_pos" -lt "$__ot_end" ] || return 1
      data.array.get "$__ot_name" "$__ot_pos" __ot_v || return 1
      __ot_pos=$((__ot_pos + 1))
      __ot_num=$((__ot_num * 128 + (__ot_v & 127)))
      [ $((__ot_v & 128)) -eq 0 ] && break
    done
    # the first sub-identifier holds the first two arcs: 40*X+Y
    if [ -z "$__ot_s" ]; then
      if [ "$__ot_num" -lt 40 ]; then __ot_s="0.$__ot_num"
      elif [ "$__ot_num" -lt 80 ]; then __ot_s="1.$((__ot_num - 40))"
      else __ot_s="2.$((__ot_num - 80))"; fi
      continue
    fi
    __ot_s="$__ot_s.$__ot_num"
  done
  eval "$4=\$__ot_s"
}
