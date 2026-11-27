shlibs.import str.isdigit

# See close.
__io_fd_close() {
    str.isdigit "$1" || return 2
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
