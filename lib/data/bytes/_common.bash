
# Same FORMAT parser as the default, plus the checked printf shared by tohex and write.
. "${SHLIBS_LIB}/data/bytes/_common"

# __data_bytes_valid_fmt NAME FORMAT WIDTH   (for tohex.bash and write.bash) every element of the
# array NAME through one printf FORMAT into __data_bytes_valid_out, status 1 unless NAME is a byte
# array.  Cheaper than data.bytes.valid followed by the printf: the case checks only the characters,
# empty elements and leading zeros, and the printf itself does the rest, failing on anything that
# is not a number (a | or a space in an element included) and making more than WIDTH characters
# for a number outside 0-255.
__data_bytes_valid_fmt() {
    shlibs.isvarname "$1" || return 2
    local IFS='|' __dbv_l
    local -i __dbv_n
    __data_bytes_valid_out=
    eval "__dbv_n=\${#$1[@]} __dbv_l=\"\${$1[*]}\""
    (( __dbv_n )) || return 0
    case "|$__dbv_l|" in
        *[!0123456789\|]*|*'||'*|*'|'0[0-9]*) return 1 ;;
    esac
    eval "printf -v __data_bytes_valid_out \"\$2\" \"\${$1[@]}\"" 2>/dev/null || return 1
    (( ${#__data_bytes_valid_out} == $3 * __dbv_n ))
}
