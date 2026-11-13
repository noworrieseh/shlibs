

__map_declare() {
    local name=$1
    typeset -gA "$name"
    for item in "${SHLIBS_MAP_CORE[@]}"; do
        alias "${name}.${item}"="__map_${item} ${name}"
    done
    alias "${name}.undeclare"="__map_undeclare ${name}"
}
