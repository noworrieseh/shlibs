
# See _readn.  zsh: read -k COUNT takes that many characters (bytes in the C locale), NULs included,
# since zsh variables can hold NUL; fewer means the stream ended.  zsh reads in bulk, faster than a
# dd at every size measured (1 KB to 64 KB), so there is no dd here; a large count is read 64 KB at
# a time, so a body never sits whole in a variable.
__net_requests_readn() {
    setopt localoptions noksharrays
    local LC_ALL=C __nrq_rn_left=$2 __nrq_rn_k __nrq_rn_c
    while (( __nrq_rn_left > 0 )); do
        __nrq_rn_k=$__nrq_rn_left
        (( __nrq_rn_k <= 65536 )) || __nrq_rn_k=65536
        __nrq_rn_c=
        IFS= read -r -k "$__nrq_rn_k" -u "$1" __nrq_rn_c
        print -rn -- "$__nrq_rn_c" >>"$3" || return 1
        (( ${#__nrq_rn_c} == __nrq_rn_k )) || return 1
        __nrq_rn_left=$(( __nrq_rn_left - __nrq_rn_k ))
    done
    return 0
}
