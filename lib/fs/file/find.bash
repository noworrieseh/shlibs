shlibs.import data.array.isarray
shlibs.import data.array.clear
shlibs.import data.array.append
shlibs.import ext.fs.find

# fs.file.find for bash (and bash 3, zsh): see the default.  find -print0 is read from a process
# substitution with read -d '', so names holding newlines stay whole.  find's status is not seen
# through the substitution: a DIR that is a directory but cannot be read gives an empty result with
# status 0.
__fs_file_find() {
    local __ffd_t= __ffd_n= __ffd_l
    while :; do
        case $1 in
            -t) case $2 in f|d|l) __ffd_t=$2 ;; *) return 2 ;; esac; shift 2 ;;
            -n) (( $# >= 2 )) || return 2; __ffd_n=$2; shift 2 ;;
            --) shift; break ;;
            -?*) return 2 ;;
            *)  break ;;
        esac
    done
    data.array.isarray "$2" || return 2
    [[ -n "$1" && -d "$1" ]] || return 1
    local __ffd_v=$2
    set -- "$1" -mindepth 1
    [[ -z "$__ffd_t" ]] || set -- "$@" -type "$__ffd_t"
    [[ -z "$__ffd_n" ]] || set -- "$@" -name "$__ffd_n"
    data.array.clear "$__ffd_v"
    while IFS= read -r -d '' __ffd_l; do
        data.array.append "$__ffd_v" "$__ffd_l"
    done < <(ext.fs.find "$@" -print0 2>/dev/null)
}
