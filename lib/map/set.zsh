
__map_set() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    # name[$2]=$3 inside eval: the key and value are expanded once and used as they are.
    # (typeset -g "${1}[$2]=$3" would evaluate the key a second time.)
    eval "${1}[\$2]=\$3"

    #local name=$1
    #local key=$2
    #local value=$3
    #typeset -g "${name}[$key]=$value"
}
