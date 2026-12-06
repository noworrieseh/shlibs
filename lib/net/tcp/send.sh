# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import net.tcp.open

# See send.  Under dash FD is the connection handle from open.sh; write to its write end.
__net_tcp_send() {
    local __nts_w
    __net_tcp_sh_wfd "$1" __nts_w || return 2
    printf '%s' "$2" >&"$__nts_w"
}
