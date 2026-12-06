# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import net.tcp.open data.bytes.write

# See sendbytes.  Under dash FD is the connection handle from open.sh; write to its write end.
__net_tcp_sendbytes() {
    local __ntsb_w
    __net_tcp_sh_wfd "$1" __ntsb_w || return 2
    data.bytes.write "$2" >&"$__ntsb_w"
}
