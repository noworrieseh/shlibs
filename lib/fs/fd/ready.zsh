shlibs.import data.array.local

# See ready.  zsh: zselect, from the zsh/zselect module; its result array is a data.array array that
# zselect writes into as a builtin target.
zmodload zsh/zselect 2>/dev/null

__fs_fd_ready() {
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    data.array.local __fs_fd_sel
    zselect -a __fs_fd_sel -t 0 -r "$1" 2>/dev/null
}
