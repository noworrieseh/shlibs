# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See avail.  sleep is a ksh93 builtin, which `command -v sleep` finds whatever PATH holds: the program is looked
# for on PATH with whence -p (a builtin; its $(...) starts no process in ksh93).
__ext_tool_sleep_avail() {
    local __etsa_p
    __etsa_p=$(whence -p sleep) && [ -n "$__etsa_p" ]
}
