
# See valid.  bash (3.2 to 5.x): the elements joined by the shell in one expansion ("${A[*]}" with
# IFS=|), not data.array.join's loop, and no copy of the array:
# - one case: only digits and |, no empty element, no leading zero, no number of four digits;
# - one arithmetic command: the elements or-ed together are below 256, so every one is (the case
#   has left nothing but numbers in the expression);
# - an element holding a | would pass both as two numbers: a second join, with spaces, must have
#   no |.
# A 16 KB array takes about 6 ms (data.array.join's loop alone takes longer).

__data_bytes_valid() {
    shlibs.isvarname "$1" || return 2
    local IFS='|' __dbv_l
    local -i __dbv_n
    eval "__dbv_n=\${#$1[@]} __dbv_l=\"\${$1[*]}\""
    if (( __dbv_n )); then
        case "|$__dbv_l|" in
            *[!0123456789\|]*|*'||'*|*'|'0[0-9]*|*[0-9][0-9][0-9][0-9]*) return 1 ;;
        esac
        (( (0|$__dbv_l) < 256 )) || return 1
        IFS=' '
        eval "__dbv_l=\"\${$1[*]}\""
        [[ $__dbv_l != *'|'* ]] || return 1
    fi
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        [[ $IFS == ' ' ]] || __dbv_l=
        printf -v "$2" '%s' "$__dbv_l"
    fi
}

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
