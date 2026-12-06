# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import fs.file.copyout data.map.get net.http.requests._util

# net.http.requests.save RESP FILE   write the body of the response RESP to FILE, byte for byte (NULs
# included): what iterating Response.iter_content into a file does.  Status 0; 1 when RESP has no
# body or FILE cannot be written; 2 when RESP is not a response or not two arguments.
#
# Dash reports a failed output redirection as status 2, and a redirection error on the command group
# can end the script.  The copy therefore runs in a subshell with stderr redirected first, and any
# failure is mapped to the documented status 1.  The stream is still byte for byte: fs.file.copyout writes
# the body file, not a shell variable.
__net_http_requests_save() {
    [ $# -eq 2 ] && [ -n "$2" ] || return 2
    __net_http_requests_istype "$1" response || return 2
    local __nrq_sv_f
    data.map.get "$1" body __nrq_sv_f
    [ -n "$__nrq_sv_f" ] && [ -f "$__nrq_sv_f" ] || return 1
    [ "$__nrq_sv_f" != "$2" ] || return 0
    ( fs.file.copyout "$__nrq_sv_f" ) 2>/dev/null >"$2" || return 1
    return 0
}
