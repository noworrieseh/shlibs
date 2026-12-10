# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import ext.tool.sleep.operand

# See sleep.  This is the program, not ksh93's builtin sleep (ext.proc.sleep chooses between providers): it is
# found on PATH with whence -p and run by its path.
__ext_tool_sleep_sleep() {
    [ $# -eq 1 ] || return 2
    local __etss_p __etss_s
    __etss_p=$(whence -p sleep) && [ -n "$__etss_p" ] || return 1
    ext.tool.sleep.operand "$1" __etss_s
    case $? in 0) ;; 1) return 1 ;; *) return 2 ;; esac
    "$__etss_p" "$__etss_s" || return 3
}
