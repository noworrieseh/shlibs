
shlibs.import map.ismap
__map_set() {
    __map_ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    # name[$2]=$3 inside eval: the key and value are expanded once and used as they are.
    # (typeset -g "${1}[$2]=$3" would evaluate the key a second time.)
    eval "${1}[\$2]=\$3"

    #local name=$1
    #local key=$2
    #local value=$3
    #typeset -g "${name}[$key]=$value"
}
