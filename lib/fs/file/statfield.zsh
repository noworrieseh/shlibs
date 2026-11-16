
# The default file first: zsh uses its __fs_file_symmode (plain parameter expansion and arithmetic);
# __fs_file_statfield and __fs_file_statall are then replaced by the zstat versions below.
. "${SHLIBS_LIB}/fs/file/statfield"

# fs.file.statfield for zsh: see the default (same fields and results).  The zstat builtin (zsh/stat)
# reads the fields with no process; -L describes a symlink itself.
zmodload -F zsh/stat b:zstat 2>/dev/null

__fs_file_statfield() {
    emulate -L zsh
    [[ -z "$3" ]] || shlibs.isvarname "$3" || return 2
    [[ -n "$2" ]] && [[ -e "$2" || -L "$2" ]] || return 1
    case $1 in
        size|mtime|atime|ctime|mode|uid|gid|nlink) ;;
        *) return 2 ;;
    esac
    local -a __fsf_v
    zstat -L -A __fsf_v "+$1" -- "$2" 2>/dev/null || return 1
    if [[ "$1" == mode ]]; then
        shlibs.retvar "$3" "$(( [##8] __fsf_v[1] & 8#7777 ))"
    else
        shlibs.retvar "$3" "$__fsf_v[1]"
    fi
}

# __fs_file_statall for zsh: see the default.  zstat fills the fields with no
# process (birth time is not available through zstat: 0).
__fs_file_statall() {
    emulate -L zsh
    [[ -n "$1" ]] && [[ -e "$1" || -L "$1" ]] || return 1
    local -A __fst_h
    local -a __fst_n
    if [[ -n "$2" ]]; then
        zstat -H __fst_h -- "$1" 2>/dev/null || return 1
        zstat -s -A __fst_n +uid -- "$1"; typeset -g __fst_user=$__fst_n[1]
        zstat -s -A __fst_n +gid -- "$1"; typeset -g __fst_group=$__fst_n[1]
    else
        zstat -L -H __fst_h -- "$1" 2>/dev/null || return 1
        zstat -L -s -A __fst_n +uid -- "$1"; typeset -g __fst_user=$__fst_n[1]
        zstat -L -s -A __fst_n +gid -- "$1"; typeset -g __fst_group=$__fst_n[1]
    fi
    local -i __fst_m=$__fst_h[mode]
    case $(( (__fst_m >> 12) & 15 )) in
        1) typeset -g __fst_type=fifo ;; 2) typeset -g __fst_type=char ;; 4) typeset -g __fst_type=dir ;;
        6) typeset -g __fst_type=block ;; 8) typeset -g __fst_type=file ;; 10) typeset -g __fst_type=link ;;
        12) typeset -g __fst_type=socket ;; *) typeset -g __fst_type=other ;;
    esac
    typeset -g __fst_perm=$(( (__fst_m >> 9) & 7 ))$(( (__fst_m >> 6) & 7 ))$(( (__fst_m >> 3) & 7 ))$(( __fst_m & 7 ))
    typeset -g __fst_size=$__fst_h[size] __fst_atime=$__fst_h[atime] __fst_mtime=$__fst_h[mtime] \
        __fst_ctime=$__fst_h[ctime] __fst_btime=0 __fst_uid=$__fst_h[uid] __fst_gid=$__fst_h[gid] \
        __fst_nlink=$__fst_h[nlink] __fst_ino=$__fst_h[inode] __fst_dev=$__fst_h[device] \
        __fst_blksize=$__fst_h[blksize] __fst_blocks=$__fst_h[blocks]
}
