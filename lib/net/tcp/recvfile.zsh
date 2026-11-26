
# See recvfile.  zsh: read -k COUNT takes that many characters (bytes in the C locale), NULs included,
# since zsh variables can hold NUL; fewer means the stream ended.  zsh reads in bulk, faster than a
# dd at every size measured (1 KB to 64 KB), so there is no dd here; a large count is read 64 KB at
# a time, so a body never sits whole in a variable.
__net_tcp_recvfile() {
    case $1:$2 in *[!0123456789:]*|:*|*:) return 2 ;; esac
    setopt localoptions noksharrays
    local LC_ALL=C __ntrf_left=$2 __ntrf_k __ntrf_c
    while (( __ntrf_left > 0 )); do
        __ntrf_k=$__ntrf_left
        (( __ntrf_k <= 65536 )) || __ntrf_k=65536
        __ntrf_c=
        IFS= read -r -k "$__ntrf_k" -u "$1" __ntrf_c
        print -rn -- "$__ntrf_c" >>"$3" || return 1
        (( ${#__ntrf_c} == __ntrf_k )) || return 1
        __ntrf_left=$(( __ntrf_left - __ntrf_k ))
    done
    return 0
}
