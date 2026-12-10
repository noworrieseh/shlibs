# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# import: ext.tool.procfs.exists
# import: ext.tool.ps.exists
# import: ext.tool.perl.exists
# import: ext.tool.python3.exists
# import: ext.tool.ps.comm
# import: ext.tool.procfs.comm
# import: ext.tool.sleep.sleep
# import: ext.tool.perl.sleep
# import: ext.tool.python3.sleep
# import: ext.tool.ps.state
# import: ext.tool.procfs.state
# import: ext.tool.ps.ppids
# import: ext.tool.procfs.ppids
# import: proc.until

# The providers of a process question agree wherever they answer (status 0 or 3); status 1 is a decline.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

test_exists_agrees_for_live_dead_and_foreign_processes() {
    local _pid _t _rc _ref _n
    sleep 30 & _n=$!
    for _pid in $$ "$_n" 1; do
        _ref=
        for _t in procfs ps perl python3; do
            _call "$_t" exists "$_pid" 2>/dev/null; _rc=$?
            [ "$_rc" != 127 ] || fail "ext.tool.$_t.exists not found"
            case $_rc in 0|3) ;; *) continue ;; esac
            [ -z "$_ref" ] && { _ref=$_rc; continue; }
            [ "$_rc" = "$_ref" ] || fail "exists $_pid ($_t): $_ref vs $_rc"
        done
    done
    kill "$_n" 2>/dev/null; wait "$_n" 2>/dev/null
    for _t in procfs ps perl python3; do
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

# _state_of PID: the state the first provider that answers gives for PID (empty when none does).
_state_of() {
    local _t _s
    for _t in procfs ps; do
        _s=; _call "$_t" state "$1" _s 2>/dev/null && { printf '%s' "$_s"; return 0; }
    done
    return 1
}
_stopped() { [ "$(_state_of "$1")" = T ]; }

# _states PID: procfs and ps give the same letter for PID wherever both answer.
_states() {
    local _a= _b= _ra _rb
    _call procfs state "$1" _a 2>/dev/null; _ra=$?
    _call ps state "$1" _b 2>/dev/null; _rb=$?
    [ "$_ra" != 127 ] && [ "$_rb" != 127 ] || fail "ext.tool.{procfs,ps}.state not found"
    case $_ra$_rb in *1*|*2*) return 0 ;; esac
    [ "$_ra/$_a" = "$_rb/$_b" ] || fail "state $1: procfs [$_ra/$_a] vs ps [$_rb/$_b]"
}

# /bin/sleep, not sleep: ksh93's sleep is a builtin, so its child would stay a ksh and never be named sleep.
test_state_agrees_for_sleeping_stopped_and_dead_processes() {
    local _n
    /bin/sleep 30 & _n=$!
    t_track "$_n"
    proc.until _comm_is_sleep "$_n" || fail "the child did not exec sleep"
    _states "$_n"
    kill -STOP "$_n"
    proc.until _stopped "$_n" || fail "the child did not stop: state $(_state_of "$_n")"
    _states "$_n"
    kill -CONT "$_n"; kill "$_n" 2>/dev/null; wait "$_n" 2>/dev/null
    _states "$_n"
}
_comm_is_sleep() {
    local _c=
    _call ps comm "$1" _c 2>/dev/null || _call procfs comm "$1" _c 2>/dev/null
    case $_c in sleep|*/sleep) return 0 ;; esac    # macOS ps gives the path the program was run by
    return 1
}

# _parent_in LIST PID: the parent LIST (lines "PID PPID", blanks allowed in front) gives for PID.
_parent_in() {
    printf '%s\n' "$1" | while read -r _p _pp; do
        [ "$_p" = "$2" ] && { printf '%s' "$_pp"; break; }
    done
}

test_ppids_agree_on_the_parent_of_a_child() {
    local _n _t _rc _l _pp _ref= _reft=
    sleep 30 & _n=$!
    t_track "$_n"
    for _t in ps procfs; do
        _l=; _call "$_t" ppids _l 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.ppids not found"
        [ "$_rc" = 0 ] || continue
        _pp=$(_parent_in "$_l" "$_n")
        [ -n "$_pp" ] || fail "ppids ($_t): no line for the child $_n"
        if [ -z "$_reft" ]; then _ref=$_pp; _reft=$_t; continue; fi
        [ "$_pp" = "$_ref" ] || fail "ppids, the child's parent: $_reft [$_ref] vs $_t [$_pp]"
    done
    [ -n "$_reft" ] || fail "ppids: no tool answered"
    kill "$_n" 2>/dev/null; wait "$_n" 2>/dev/null
}
