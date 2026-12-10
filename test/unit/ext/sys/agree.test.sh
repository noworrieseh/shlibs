# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# import: ext.tool.uname
# import: ext.tool.perl
# import: ext.tool.python3
# import: ext.tool.getconf
# import: ext.tool.id.uid
# import: ext.tool.id.username
# import: ext.tool.perl.uid
# import: ext.tool.perl.username
# import: ext.tool.python3.uid
# import: ext.tool.python3.username
# import: ext.tool.getconf.cpus
# import: ext.tool.nproc.cpus
# import: ext.tool.sysctl.cpus
# import: ext.tool.procfs.cpus
# import: ext.tool.od.endian
# import: ext.tool.hexdump.endian
# import: ext.tool.python3.cpus

# Every provider that answers gives the answer of the first (real) tool; one that declines (status 1) is not compared.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _agree FUNCTION "TOOLS" ARGS...: ARGS then an out variable; every tool after the first must equal the first.
_agree() {
    local _f=$1 _rest=$2 _t _ref= _have_ref=0 _rc
    shift 2
    while [ -n "$_rest" ]; do    # zsh does not split an unquoted variable
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _o=; _call "$_t" "$_f" "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        [ "$_rc" = 0 ] || continue
        if [ "$_have_ref" = 0 ]; then _ref=$_o; _have_ref=1
        else [ "$_o" = "$_ref" ] || fail "$_f $* ($_t): [$_ref] vs [$_o]"; fi
    done
    [ "$_have_ref" = 1 ] || fail "$_f $*: no tool answered"
}

test_system_fields() {
    _agree system_name 'uname perl python3'
    _agree machine 'uname perl python3'
    _agree node_name 'uname perl python3'
    _agree release 'uname perl python3'
}
test_uid()   { _agree uid 'id perl python3'; }
test_username() { _agree username 'id perl python3'; }
test_long_bit() { _agree long_bit 'getconf python3'; }
test_cpus() { _agree cpus 'getconf nproc sysctl procfs python3'; }
test_endian() { _agree endian 'od hexdump perl python3'; }

test_perf() {
    assert_perf 12000 30 'ext.tool.uname.system_name t'
}
