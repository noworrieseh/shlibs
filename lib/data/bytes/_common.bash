# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# Same FORMAT parser as the default, plus the checked printf shared by tohex and write.
shlibs.base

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

# __data_bytes_codes STR ARRAY   append the byte values of the characters of STR to the native bash
# array ARRAY (a local of the caller; checked by it).  The caller sets LC_ALL=C, so a character is a
# byte; STR holds no NUL (a bash string cannot).  One printf -v '%d' "'c" per character; bash 3.2 gives
# a byte above 127 as a negative number, so 256 is added back.  The string is cut into pieces of 256
# first, because ${s:i:1} far into a long string costs its length (a loop over 16 KB grew to 2.6 s in
# net.tcp.recv.bash, IO.md 4.4), and the values go to a local array appended to ARRAY once.  Shared by
# fromstr.bash, read.bash, random.bash and io.fd.read's read.bash.
__data_bytes_codes() {
    local __dbc_s __dbc_v __dbc_off=0 __dbc_i __dbc_k __dbc_n=${#1}
    local -a __dbc_o=()
    (( __dbc_n )) || return 0
    while (( __dbc_off < __dbc_n )); do
        __dbc_s=${1:__dbc_off:256}
        __dbc_k=${#__dbc_s}
        for (( __dbc_i = 0; __dbc_i < __dbc_k; __dbc_i++ )); do
            printf -v __dbc_v '%d' "'${__dbc_s:__dbc_i:1}"
            (( __dbc_v >= 0 )) || __dbc_v=$(( __dbc_v + 256 ))
            __dbc_o+=("$__dbc_v")
        done
        __dbc_off=$(( __dbc_off + 256 ))
    done
    eval "$2+=(\"\${__dbc_o[@]}\")"
}
