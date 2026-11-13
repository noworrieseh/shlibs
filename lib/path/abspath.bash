
__path_abspath() {
    [[ -n "$1" ]] || return 1
    optionuse extglob

    local __shlibs_path="$1" __shlibs_prefix
    [[ "$__shlibs_path" == /* ]] || __shlibs_path="$PWD/$__shlibs_path"

    __shlibs_path="${__shlibs_path//+(\/)/\/}"
    __shlibs_path="${__shlibs_path//\/+(\.\/)/\/}"
    __shlibs_path="${__shlibs_path%/.}"

    __shlibs_path="${__shlibs_path%/}/"
    while [[ "$__shlibs_path" == */../* ]]; do
        __shlibs_prefix="${__shlibs_path%%/../*}"
        __shlibs_path="${__shlibs_prefix%/*}/${__shlibs_path#*/../}"
    done

    [[ "$__shlibs_path" != "/" ]] && __shlibs_path="${__shlibs_path%/}"
    [[ -z "$__shlibs_path" ]] && __shlibs_path="/"

    optiondone

    if [[ -n "$2" ]]; then
        [[ "$2" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || return 2
        printf -v "$2" '%s' "$__shlibs_path"
    else
        printf '%s\n' "$__shlibs_path"
    fi
}
