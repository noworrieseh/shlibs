
# import: ext.uname.uname
# import: ext.perl.uname
# import: ext.python3.uname
# import: ext.id.uid
# import: ext.id.username
# import: ext.perl.uid
# import: ext.perl.username
# import: ext.python3.uid
# import: ext.python3.username
# import: ext.getconf.getconf
# import: ext.python3.getconf
# import: ext.getconf.cpus
# import: ext.nproc.cpus
# import: ext.sysctl.cpus
# import: ext.procfs.cpus
# import: ext.python3.cpus

# Every provider that answers gives the answer of the first (real) tool; one that declines (status 1) is not compared.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _agree FUNCTION "TOOLS" ARGS...: ARGS then an out variable; every tool after the first must equal the first.
_agree() {
    local _f=$1 _rest=$2 _t _ref= _have_ref=0 _rc
    shift 2
    while [ -n "$_rest" ]; do    # zsh does not split an unquoted variable
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _o=; _call "$_t" "$_f" "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.$_t.$_f not found"
        [ "$_rc" = 0 ] || continue
        if [ "$_have_ref" = 0 ]; then _ref=$_o; _have_ref=1
        else [ "$_o" = "$_ref" ] || fail "$_f $* ($_t): [$_ref] vs [$_o]"; fi
    done
    [ "$_have_ref" = 1 ] || fail "$_f $*: no tool answered"
}

test_uname() { local _fl; for _fl in s m n r; do _agree uname 'uname perl python3' "$_fl"; done; }
test_uid()   { _agree uid 'id perl python3'; }
test_username() { _agree username 'id perl python3'; }
test_getconf() {
    local _n
    for _n in PAGESIZE PAGE_SIZE _NPROCESSORS_ONLN ARG_MAX CLK_TCK OPEN_MAX; do _agree getconf 'getconf python3' "$_n"; done
}
test_cpus() { _agree cpus 'getconf nproc sysctl procfs python3'; }
