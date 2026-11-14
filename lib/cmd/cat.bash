
# See cat.  bash and zsh: read -r -d '' splits the input at NUL bytes, and each part is written
# back with the NUL that ended it; the last part has none.  The C locale keeps read from treating
# the bytes as characters.  Unlike bash_data.sh's tb_cat, a FILE that cannot be read does not cut
# short the files after it.
__cmd_cat_one() {
    local __cmd_cat_c
    while IFS= read -r -d '' __cmd_cat_c; do
        printf '%s\0' "$__cmd_cat_c" || return 1
    done
    printf '%s' "$__cmd_cat_c"
}

__cmd_cat() {
    local LC_ALL=C __cmd_cat_f __cmd_cat_rc=0
    [[ $# -gt 0 ]] || set -- -
    for __cmd_cat_f in "$@"; do
        if [[ $__cmd_cat_f == - ]]; then
            __cmd_cat_one || __cmd_cat_rc=1
        elif [[ -r $__cmd_cat_f && ! -d $__cmd_cat_f ]]; then
            __cmd_cat_one <"$__cmd_cat_f" || __cmd_cat_rc=1
        else
            printf 'cmd.cat: %s: cannot read\n' "$__cmd_cat_f" >&2
            __cmd_cat_rc=1
        fi
    done
    return $__cmd_cat_rc
}
