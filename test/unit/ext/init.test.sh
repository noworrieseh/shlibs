# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs
# import: ext.proc
# import: ext.sys
# import: ext.text

# The loader sources lib/<lib>/__init__ when a whole library is imported (lib/shlibs/import), so every ext
# library has one, it lists every function file of its library, and nothing it lists is missing.  The topic
# libraries are directories of lib/ext; the tool libraries (ext.tool.TOOL) are directories of lib/ext/tool.

# Internal helpers that other functions import and that a whole-library import does not need to load.
_helpers=' ext.bytes.opts ext.bytes.copyrun ext.tool.openssl.probe ext.tool.openssl.args ext.tool.openssl.add ext.tool.gnutls.args ext.tool.gnutls.add ext.text.ereguard ext.tool.sysctl.cpus '
# ext.tool.python holds two old files (now_sec, now_millis) that nothing uses; ext.tool.python3 replaced it.
_stale=' tool/python '

# _libs: every library by its public prefix (ext.fs, ext.tool.date, ...).  Stale libraries without an
# __init__ are not libraries the loader can import whole.
_libs() {
    (cd "$TEST_ROOT/lib/ext" && for _d in */; do
        _d=${_d%/}
        [ "$_d" = tool ] && continue
        [ -f "${_d}__init__" ] && printf 'ext.%s\n' "$_d"
    done
    cd "$TEST_ROOT/lib/ext/tool" && for _d in */; do
        _d=${_d%/}
        [ -f "${_d}__init__" ] && printf 'ext.tool.%s\n' "$_d"
    done)
}

# _dir PREFIX: the library's directory, from the public name's dots.
_dir() { printf '%s/lib/%s\n' "$TEST_ROOT" "$(printf '%s' "$1" | tr . /)"; }

test_every_ext_library_directory_has_an_init() {
    _bad=$(
        for _base in "$TEST_ROOT/lib/ext" "$TEST_ROOT/lib/ext/tool"; do
            (cd "$_base" && for _d in */; do
                _d=${_d%/}
                case $_base in */tool) _name=tool/$_d ;; *) [ "$_d" = tool ] && continue; _name=$_d ;; esac
                case $_stale in *" $_name "*) continue ;; esac
                [ -f "$_d/__init__" ] || printf ' %s' "$_name"
                [ ! -f "$_d/__init" ] || printf ' %s(__init)' "$_name"
            done)
        done)
    [ -z "$_bad" ] || fail "no __init__ (or a stray __init):$_bad"
}

test_every_function_an_init_imports_has_a_file() {
    _bad=$(_libs | while IFS= read -r _l; do
        _path=$(_dir "$_l")
        grep -E '^shlibs\.import '"$_l"'\.[A-Za-z0-9_]+' "$_path/__init__" |
            sed 's/^shlibs\.import //' | while IFS= read -r _m; do
                _f=${_m#$_l.}
                [ -f "$_path/$_f" ] || printf ' %s' "$_m"
            done
    done)
    [ -z "$_bad" ] || fail "imported by an __init__ but no file:$_bad"
}

test_every_public_function_file_is_listed_by_its_init() {
    _bad=$(_libs | while IFS= read -r _l; do
        _path=$(_dir "$_l")
        _fn=__$(printf '%s' "$_l" | tr . _)
        for _p in "$_path"/*; do
            _f=${_p##*/}
            if [ "$_f" = __init__ ] || [ "$_f" = DESIGN.md ]; then
                continue
            fi
            case $_helpers in *" $_l.$_f "*) continue ;; esac
            grep -q "^${_fn}_${_f}()" "$_p" 2>/dev/null || continue
            grep -qE "^shlibs\.import $_l\.$_f\$" "$_dir/__init__" || printf ' %s.%s' "$_l" "$_f"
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
