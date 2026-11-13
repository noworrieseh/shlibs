
__map_get() {
    [[ -n "$3" ]] && typeset -g "${3}=${${(P)1}[$2]}" || print -r -- "${${(P)1}[$2]}"
}

#__map_get_old2() {
#    local name=$1
#    local key=$2
#    if [[ -n "$3" ]]; then
#    if [ $# -gt 2 ]; then
#        typeset -g "${3}=${${(P)name}[$key]}"
#    else
#        print -r -- "${${(P)name}[$key]}"
#    fi
#}

#__map_get_old() {
#    local name=$1
#    local key=$2
#    local result=${${(P)name}[$key]}
#    if [[ -n "$3" ]]; then
#        typeset -g "${3}=$result"
#    else
#        print -r -- "$result"
#    fi
#}
