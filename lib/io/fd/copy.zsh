# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See copy.  zsh: read -k COUNT takes that many characters (bytes in the C locale), NULs included,
# since zsh variables can hold NUL; fewer means the stream ended.  zsh reads in bulk, faster than a dd
# at every size measured (1 KB to 64 KB), so there is no dd here; a large count is read 64 KB at a
# time, so a body never sits whole in a variable.  Moved from net.tcp.recvfile.zsh.
__io_fd_copy() {
    [[ $# -eq 2 || $# -eq 3 ]] || return 2
    str.isdigit "$1" "$2" || return 2
    [[ $# -eq 2 ]] || shlibs.isvarname "$3" || return 2
    setopt localoptions noksharrays
    local LC_ALL=C __io_fc_left=$((10#$2)) __io_fc_k __io_fc_c __io_fc_got=0
    while (( __io_fc_left > 0 )); do
        __io_fc_k=$__io_fc_left
        (( __io_fc_k <= 65536 )) || __io_fc_k=65536
        __io_fc_c=
        IFS= read -r -k "$__io_fc_k" -u "$1" __io_fc_c
        print -rn -- "$__io_fc_c" || break
        __io_fc_got=$(( __io_fc_got + ${#__io_fc_c} ))
        (( ${#__io_fc_c} == __io_fc_k )) || break
        __io_fc_left=$(( __io_fc_left - __io_fc_k ))
    done
    [[ $# -lt 3 ]] || eval "$3=\$__io_fc_got"
    (( __io_fc_got > 0 || 10#$2 == 0 ))
}
