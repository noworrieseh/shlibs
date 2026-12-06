# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit ext.bytes.read

# See readwords.  zsh: read -k COUNT takes that many characters (bytes in the C locale), NULs included,
# since zsh variables can hold NUL; it blocks until COUNT or the end, so fewer means the end.  The
# characters become byte values in one printf ("'c" is the code of c; "'" followed by a NUL gives 0).
# Up to 16384 bytes that is as fast as dd | od or faster (84 us for 5 bytes, 10 ms for 16 KB, IO.md
# section 4.4); above, the dd loop, written here because zsh does not split $var for set --.
__io_fd_readwords() {
    [[ $# -eq 3 || $# -eq 4 ]] || return 2
    str.isdigit "$1" "$2" || return 2
    shlibs.isvarname "$3" || return 2
    [[ $# -eq 3 ]] || shlibs.isvarname "$4" || return 2
    setopt localoptions noksharrays
    local LC_ALL=C __io_fr_n=$((10#$2)) __io_fr_c __io_fr_r= __io_fr_l __io_fr_got=0
    local -a __io_fr_ch __io_fr_w
    if (( __io_fr_n > 0 && __io_fr_n <= 16384 )); then
        IFS= read -r -k "$__io_fr_n" -u "$1" __io_fr_c
        if (( ${#__io_fr_c} > 0 )); then
            __io_fr_ch=("${(@s::)__io_fr_c}")
            printf -v __io_fr_r '%d ' "'"${^__io_fr_ch}
            __io_fr_r=${__io_fr_r% }
        fi
        __io_fr_got=${#__io_fr_c}
    else
        while (( __io_fr_got < __io_fr_n )); do
            ext.bytes.read "$((__io_fr_n - __io_fr_got))" __io_fr_l <&"$1" || break
            __io_fr_w=(${=__io_fr_l})
            (( ${#__io_fr_w} > 0 )) || break
            __io_fr_got=$(( __io_fr_got + ${#__io_fr_w} ))
            __io_fr_r="$__io_fr_r${__io_fr_r:+ }${__io_fr_w[*]}"
        done
    fi
    eval "$3=\$__io_fr_r"
    [[ $# -eq 3 ]] || eval "$4=\$__io_fr_got"
    (( __io_fr_got > 0 || __io_fr_n == 0 ))
}
