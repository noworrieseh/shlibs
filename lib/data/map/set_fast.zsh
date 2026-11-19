
# data.map.set_fast NAME KEY VALUE (see set_fast).  zsh: name[$2]=$3 inside eval, as data.map.set
# does (the key and value are expanded once), without its checks.
__data_map_set_fast() {
    eval "${1}[\$2]=\$3"
}
