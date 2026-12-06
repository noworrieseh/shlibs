# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m

# The names of lib/m/__aliases__ (lib/shlibs/_aliases has the format): `shlibs.import m` makes every
# row for every type, each an alias whose function is loaded; importing one name makes only that
# one (checked in a child shell, since this file imports all of m).

# __nt_rows OUT: every name the table declares, placeholders filled in, space-separated
__nt_rows() {
    local __l __n __x __v __o= __vals __pre __post
    while read -r __n __x __l; do
        case $__n in ''|'#'*) continue ;; esac
        if [ "$__x" = = ]; then eval "__nt_V_$__n=\$__l"; continue; fi
        case $__n in
            *'{'*'}'*)
                __pre=${__n%%'{'*} __post=${__n#*'}'} __v=${__n#*'{'} __v=${__v%%'}'*}
                eval "__vals=\$__nt_V_$__v"
                # eval: the values split into words in zsh too
                eval "for __x in $__vals; do __o=\"\$__o \$__pre\$__x\$__post\"; done"
                ;;
            *) __o="$__o $__n" ;;
        esac
    done < "$SHLIBS_LIB/m/__aliases__"
    eval "$1=\$__o"
}

# __nt_child SCRIPT: run SCRIPT (shell lines) in a new shell of the kind under test, OUT its output
__nt_child() {
    printf '%s\n' ". \"$TEST_ROOT/shlibs\"" "$1" > "$TEST_DIR/child"
    run '"$TEST_SHELL_CMD" "$TEST_DIR/child"'
}

test_every_row_is_an_alias_with_a_loaded_function() {
    __nt_rows names
    n=0 bad=
    eval "set -- $names"
    for name in "$@"; do
        n=$((n + 1))
        if ! alias "$name" >/dev/null 2>&1; then bad="$bad $name"; continue; fi
    done
    assert_empty "$bad" "names not made by shlibs.import m"
    # 8 int and 4 float types: 456 typed names, the rest m.fix.* and m.float.*
    [ "$n" -ge 500 ] || fail "only $n names in the table"
    # every row's function (its TARGET's first word) is loaded
    while read -r name needs fn rest; do
        case $name in ''|'#'*) continue ;; esac
        [ "$needs" != = ] || continue
        type "$fn" >/dev/null 2>&1 || fail "$fn ($name) is not loaded"
    done < "$SHLIBS_LIB/m/__aliases__"
}

test_typed_call_for_every_type() {
    for t in i8:127 i16:32767 i32:2147483647 i64:9223372036854775807 u8:255 u16:65535 \
             u32:4294967295 u64:18446744073709551615; do
        r=; eval "m.${t%:*}.add 2 3 r"; assert_eq 5 "$r" "m.${t%:*}.add"
        r=; eval "m.${t%:*}.max r"; assert_eq "${t#*:}" "$r" "m.${t%:*}.max"
    done
    for t in f16 bf16 f32 f64; do
        r=; eval "m.$t.add 1 2 r"; assert_eq 3 "$r" "m.$t.add"
        r=; eval "m.$t.mul 1.5 2 r"; assert_eq 3 "$r" "m.$t.mul"
    done
    r=; m.u8.add_wrap 250 10 r; assert_eq 4 "$r"
    assert_rc 1 'm.i8.add 100 100 r'
}

test_one_import_makes_one_name() {
    __nt_child 'shlibs.import m.i32.add
for n in m.i32.add m.i32.sub m.u8.add m.fix.add m.i32; do
    if alias "$n" >/dev/null 2>&1; then printf "%s " "$n"; fi
done
m.i32.add 5 7 r; printf "%s" "$r"'
    assert_eq "m.i32.add 12" "$OUT" "$ERR"
}

test_import_of_a_type_makes_its_names() {
    __nt_child 'shlibs.import m.i32
for n in m.i32.add m.i32.toword m.i32.add_fast m.i64.add m.fix.add; do
    if alias "$n" >/dev/null 2>&1; then printf "%s " "$n"; fi
done'
    assert_eq "m.i32.add m.i32.toword m.i32.add_fast " "$OUT" "$ERR"
}

test_import_of_fix_makes_no_typed_names() {
    __nt_child 'shlibs.import m.fix
for n in m.fix.add m.fix.rotl_fast m.i32.add m.float.add; do
    if alias "$n" >/dev/null 2>&1; then printf "%s " "$n"; fi
done'
    assert_eq "m.fix.add m.fix.rotl_fast " "$OUT" "$ERR"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 200 'm.i32.add 5 7 r' 'typed call'
    assert_perf 5000 20 'unalias m.i64.mul 2>/dev/null; shlibs.import m.i64.mul' 'import one table name'
}
