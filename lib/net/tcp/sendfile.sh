# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import net.tcp.open fs.file.copyout

# See sendfile.  Under dash FD is the connection handle from open.sh; write to its write end.
__net_tcp_sendfile() {
    local __ntsf_w
    __net_tcp_sh_wfd "$1" __ntsf_w || return 2
    fs.file.copyout "$2" >&"$__ntsf_w"
}
