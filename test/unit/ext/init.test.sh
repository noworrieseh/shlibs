# import: ext.fs
# import: ext.proc
# import: ext.sys
# import: ext.text

# The loader sources lib/<lib>/__init__ when a whole library is imported (lib/shlibs/import), so every ext
# library has one, it lists every function file of its library, and nothing it lists is missing.

# Internal helpers that other functions import and that a whole-library import does not need to load.
_helpers=' bytes.opts bytes.copyrun openssl.probe openssl.args openssl.add gnutls.args gnutls.add text.ereguard sysctl.cpus '
# ext/python holds two old files (now_sec, now_millis) that nothing uses; ext.python3 replaced it.
_stale=' python '

_libs() { (cd "$TEST_ROOT/lib/ext" && for _d in */; do [ -f "${_d}__init__" ] && printf '%s\n' "${_d%/}"; done); }

test_every_ext_library_directory_has_an_init() {
    _bad=$(cd "$TEST_ROOT/lib/ext" && for _d in */; do
        _d=${_d%/}
        if [ "${_stale#*" $_d "}" != "$_stale" ]; then
            continue
        fi
        [ -f "$_d/__init__" ] || printf ' %s' "$_d"
        [ ! -f "$_d/__init" ] || printf ' %s(__init)' "$_d"
    done)
    [ -z "$_bad" ] || fail "no __init__ (or a stray __init):$_bad"
}

test_every_function_an_init_imports_has_a_file() {
    _bad=$(_libs | while IFS= read -r _l; do
        grep -E '^shlibs\.import ext\.'"$_l"'\.[A-Za-z0-9_]+' "$TEST_ROOT/lib/ext/$_l/__init__" |
            sed 's/^shlibs\.import //' | while IFS= read -r _m; do
                _f=${_m#ext.$_l.}
                [ -f "$TEST_ROOT/lib/ext/$_l/$_f" ] || printf ' %s' "$_m"
            done
    done)
    [ -z "$_bad" ] || fail "imported by an __init__ but no file:$_bad"
}

test_every_public_function_file_is_listed_by_its_init() {
    _bad=$(_libs | while IFS= read -r _l; do
        for _p in "$TEST_ROOT/lib/ext/$_l"/*; do
            _f=${_p##*/}
            if [ "$_f" = __init__ ] || [ "$_f" = DESIGN.md ]; then
                continue
            fi
            if [ "${_helpers#*" $_l.$_f "}" != "$_helpers" ]; then
                continue
            fi
            grep -q "^__ext_${_l}_${_f}()" "$_p" 2>/dev/null || continue
            grep -qE "^shlibs\.import ext\.$_l\.$_f\$" "$TEST_ROOT/lib/ext/$_l/__init__" || printf ' ext.%s.%s' "$_l" "$_f"
        done
    done)
    [ -z "$_bad" ] || fail "defines a function but is not in its __init__:$_bad"
}

test_whole_library_imports_define_functions() {
    ext.fs.remove; _a=$?
    ext.proc.sleep; _b=$?
    ext.sys.system_name x y; _c=$?
    ext.text.lt; _d=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"; assert_eq 2 "$_c"; assert_eq 2 "$_d"
}
