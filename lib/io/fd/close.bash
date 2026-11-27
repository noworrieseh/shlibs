shlibs.import str.isdigit

# See close.  bash 4.1+.
#if shlibs.bashbefore 4 1; then . "${SHLIBS_LIB}/io/fd/close"; return; fi
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_close() {
    str.isdigit "$1" || return 2
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
