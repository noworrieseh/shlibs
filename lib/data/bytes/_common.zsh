# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# Same FORMAT parser as the default, plus the zsh version of the checked printf.
shlibs.import data.bytes.valid
shlibs.base

# __data_bytes_valid_fmt NAME FORMAT WIDTH   (for tohex.zsh and write.zsh) as in valid.bash: every
# element through one printf FORMAT into __data_bytes_valid_out, status 1 unless NAME is a byte
# array.  Here the full check is as cheap as a partial one, so it is data.bytes.valid's.
__data_bytes_valid_fmt() {
    __data_bytes_valid_out=
    __data_bytes_valid "$1" || return
    setopt localoptions noksharrays
    [[ -z ${(tP)1} ]] || (( ${#${(@P)1}} == 0 )) || printf -v __data_bytes_valid_out "$2" "${(@P)1}"
}
