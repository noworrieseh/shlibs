# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# import: ext.tool.ps.exists
# import: ext.tool.perl.exists
# import: ext.tool.python3.exists
# import: ext.tool.ps.comm
# import: ext.tool.procfs.comm
# import: ext.tool.sleep.sleep
# import: ext.tool.perl.sleep
# import: ext.tool.python3.sleep

# The providers of a process question agree wherever they answer (status 0 or 3); status 1 is a decline.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

test_exists_agrees_for_live_dead_and_foreign_processes() {
    local _pid _t _rc _ref _n
    sleep 30 & _n=$!
    for _pid in $$ "$_n" 1; do
        _ref=
        for _t in ps perl python3; do
            _call "$_t" exists "$_pid" 2>/dev/null; _rc=$?
            [ "$_rc" != 127 ] || fail "ext.tool.$_t.exists not found"
            case $_rc in 0|3) ;; *) continue ;; esac
            [ -z "$_ref" ] && { _ref=$_rc; continue; }
            [ "$_rc" = "$_ref" ] || fail "exists $_pid ($_t): $_ref vs $_rc"
        done
    done
    kill "$_n" 2>/dev/null; wait "$_n" 2>/dev/null
    for _t in ps perl python3; do
        _call "$_t" exists "$_n" 2>/dev/null; _rc=$?
        case $_rc in 0) fail "exists dead pid ($_t): 0" ;; esac
    done
}

test_comm_agrees_for_this_process_and_a_sleeper() {
    local _n _a _b
    sleep 30 & _n=$!
    _call ps comm "$_n" _a 2>/dev/null; _call procfs comm "$_n" _b 2>/dev/null
    kill "$_n" 2>/dev/null; wait "$_n" 2>/dev/null
    [ -z "$_b" ] || [ "$_a" = "$_b" ] || fail "comm: ps [$_a] vs procfs [$_b]"
}

test_sleep_all_return_status_0() {
    local _t
    for _t in sleep perl python3; do
        _call "$_t" sleep 0.01 2>/dev/null || fail "ext.tool.$_t.sleep 0.01: $?"
    done
}
