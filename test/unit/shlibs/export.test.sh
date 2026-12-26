# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.export
# import: fs.file.read

# Each test exports for the shell under test and runs the bundle with it.  bash3 is bash 3.2: its
# bundles are made for bash, like every bash's.
__xt_shell() {
    case $TEST_SHELL in bash3) XT_SHELL=bash ;; *) XT_SHELL=$TEST_SHELL ;; esac
}

# a script that loads shlibs from the tree, as scripts do
__xt_script() {
    cat > "$TEST_DIR/greet" <<EOF
#!/usr/bin/env bash
# Usage:
#   greet [--name NAME]
#
# Options:
#   --name NAME   who [default: world]

. "$TEST_ROOT/shlibs"
shlibs.import docopt str.upper data.map

main() {
    local usage n w
    docopt.read "\$SHLIBS_CALLER" usage
    docopt.parse "\$usage" "\$@" || return
    docopt.value --name n
    str.upper "\$n" n
    data.map.global M
    data.map.set M who "\$n"
    data.map.get M who w
    printf 'hello %s\n' "\$w"
}
main "\$@"
EOF
}

test_module_bundle_runs_the_function() {
    __xt_shell
    assert_ok 'shlibs.export str.upper "$XT_SHELL" "$TEST_DIR/upper" 2>/dev/null'
    assert_file "$TEST_DIR/upper"
    run '"$TEST_SHELL_CMD" "$TEST_DIR/upper" "abc def"'
    assert_eq 0 "$RC" "$ERR"
    assert_eq "ABC DEF" "$OUTL"
}

test_slash_name_is_a_module() {
    __xt_shell
    assert_ok 'shlibs.export str/lower "$XT_SHELL" "$TEST_DIR/lower" 2>/dev/null'
    run '"$TEST_SHELL_CMD" "$TEST_DIR/lower" ABC'
    assert_eq abc "$OUTL" "$ERR"
}

test_bundle_needs_no_library_tree() {
    __xt_shell
    shlibs.export str.upper "$XT_SHELL" "$TEST_DIR/upper" 2>/dev/null
    # the tree is found through HOME; the bundle must not look for it
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/upper" x'
    assert_eq 0 "$RC" "$ERR"
    assert_eq X "$OUTL"
}

test_script_bundle_behaves_as_the_script() {
    __xt_shell
    __xt_script
    run '"$TEST_SHELL_CMD" "$TEST_DIR/greet" --name ann'
    assert_eq "hello ANN" "$OUTL" "the script itself: $ERR"
    assert_ok 'shlibs.export "$TEST_DIR/greet" "$XT_SHELL" "$TEST_DIR/greet.x" 2>/dev/null'
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/greet.x" --name ann'
    assert_eq 0 "$RC" "$ERR"
    assert_eq "hello ANN" "$OUTL"
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/greet.x"'
    assert_eq "hello WORLD" "$OUTL" "$ERR"
}

# A bundle names its shell as the loader does (SHLIBS_SHELL is dash under dash, not sh: shlibs.hasfunc
# and shlibs.getfunc test for it).
test_bundle_names_the_shell_as_the_loader_does() {
    __xt_shell
    cat > "$TEST_DIR/who" <<EOF
. "$TEST_ROOT/shlibs"
shlibs.import str.upper
printf '%s %s\\n' "\$SHLIBS_SHELL" "\$SHLIBS_SHELL_INT"
EOF
    run '"$TEST_SHELL_CMD" "$TEST_DIR/who"'
    want=$OUTL
    assert_nonempty "$want" "the script itself: $ERR"
    assert_ok 'shlibs.export "$TEST_DIR/who" "$XT_SHELL" "$TEST_DIR/who.x" 2>/dev/null'
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/who.x"'
    assert_eq "$want" "$OUTL" "$ERR"
}

test_script_keeps_its_first_lines_and_loses_the_loader() {
    __xt_shell
    __xt_script
    shlibs.export "$TEST_DIR/greet" "$XT_SHELL" "$TEST_DIR/greet.x" 2>/dev/null
    fs.file.read "$TEST_DIR/greet.x" t
    case $t in
        *'#'*'Usage:'*'# ---- shlibs bundle'*) ;;
        *) fail "the usage comment does not come before the bundle" ;;
    esac
    case $t in
        *"$TEST_ROOT/shlibs"*) fail "the line that loads shlibs is still there" ;;
    esac
    case $XT_SHELL in
        dash) assert_eq '#!/bin/sh' "${t%%"
"*}" ;;
        *) assert_eq "#!/usr/bin/env $XT_SHELL" "${t%%"
"*}" ;;
    esac
}

# names from a library's __aliases__ table (lib/m/__aliases__): the table and the modules its rows need
# come into the bundle, and the bundle makes only the names imported, as shlibs.import does
test_table_names_are_bundled() {
    __xt_shell
    cat > "$TEST_DIR/tbl" <<EOF
#!/bin/sh
. "$TEST_ROOT/shlibs"
shlibs.import m.i32.add m.fix
m.i32.add 5 7 r; printf '%s ' "\$r"
m.fix.add_wrap i16 32767 1 r; printf '%s ' "\$r"
if alias m.u8.add >/dev/null 2>&1; then echo extra; else echo only; fi
EOF
    run 'shlibs.export "$TEST_DIR/tbl" "$XT_SHELL" "$TEST_DIR/tbl.x"'
    assert_eq 0 "$RC"
    assert_empty "$ERR"
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/tbl.x"'
    assert_eq "12 -32768 only" "$OUTL" "$ERR"
}

test_whole_table_library_is_bundled() {
    __xt_shell
    cat > "$TEST_DIR/all" <<EOF
#!/bin/sh
. "$TEST_ROOT/shlibs"
shlibs.import m
m.u8.add_wrap 250 10 r; printf '%s ' "\$r"
m.f32.add 0.1 0.2 r; printf '%s\n' "\$r"
EOF
    run 'shlibs.export "$TEST_DIR/all" "$XT_SHELL" "$TEST_DIR/all.x"'
    assert_eq 0 "$RC"
    assert_empty "$ERR"
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/all.x"'
    assert_eq "4 0.3" "$OUTL" "$ERR"
}

test_library_files_read_as_data_are_bundled() {
    # cmd.curl reads its usage from lib/cmd/curl with docopt.read
    __xt_shell
    shlibs.export cmd.curl "$XT_SHELL" "$TEST_DIR/curl" 2>/dev/null
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/curl" --help'
    assert_eq 0 "$RC" "$ERR"
    assert_contains "$OUT" "Usage: cmd.curl"
}

test_library_bundle_can_be_sourced() {
    __xt_shell
    shlibs.export data.map "$XT_SHELL" "$TEST_DIR/map" 2>/dev/null
    printf '%s\n' ". \"$TEST_DIR/map\"" 'data.map.global M; data.map.set M k v; data.map.get M k' > "$TEST_DIR/use"
    run 'HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/use"'
    assert_eq v "$OUTL" "$ERR"
    # loading says nothing: lib/log's variant files start from their base (shlibs.base) in every shell
    assert_eq "" "$ERR"
}

# a variant that starts from another file (shlibs.base, shlibs.base bash: lib/cmd/cat.zsh) gets it
# from the bundle
test_variant_base_is_bundled() {
    __xt_shell
    assert_ok 'shlibs.export cmd.cat "$XT_SHELL" "$TEST_DIR/cat" 2>/dev/null'
    run 'printf "a\nb\n" | HOME=/nonexistent "$TEST_SHELL_CMD" "$TEST_DIR/cat"'
    assert_eq 0 "$RC" "$ERR"
    assert_eq "a
b" "$OUTL"
    assert_eq "" "$ERR"
}

test_bundle_refuses_another_shell() {
    __xt_shell
    case $XT_SHELL in zsh) other=bash ;; *) other=zsh ;; esac
    shlibs.export str.upper "$other" "$TEST_DIR/upper" 2>/dev/null
    run '"$TEST_SHELL_CMD" "$TEST_DIR/upper" x'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "made for $other"
}

test_computed_import_is_reported() {
    __xt_shell
    printf '%s\n' '#!/bin/sh' ". \"$TEST_ROOT/shlibs\"" 'x=str.lower' 'shlibs.import "$x"' 'echo ran' > "$TEST_DIR/dyn"
    run 'shlibs.export "$TEST_DIR/dyn" "$XT_SHELL" "$TEST_DIR/dyn.x"'
    assert_eq 0 "$RC"
    assert_contains "$ERR" "not followed"
    # and at run time the module is not there
    run '"$TEST_SHELL_CMD" "$TEST_DIR/dyn.x"'
    assert_contains "$ERR" "str.lower is not in this bundle"
    assert_eq ran "$OUTL"
}

test_imports_in_text_are_not_followed() {
    # `echo "use shlibs.import x"` is not an import; an import after an operator is
    __shlibs_export_scan 'echo "use shlibs.import no.such"
true && shlibs.import str.lower 2>/dev/null
    shlibs.import str.upper   # lazy: not top level
shlibs.import \
    data.map.get data.map.set' m d f y
    assert_eq "str.lower str.upper data.map.get data.map.set" "$m"
    assert_eq " m:str.lower m:data.map.get m:data.map.set" "$d" "the top-level ones"
}

test_sourced_files_are_found() {
    __shlibs_export_scan '. "${SHLIBS_LIB}/a/b.bash"
x() { docopt.read "$SHLIBS_LIB/cmd/curl" u; }' m d f y
    assert_eq "a/b.bash cmd/curl" "$f"
    assert_eq " f:a/b.bash" "$d" "only a top-level source is part of the file"
}

test_unknown_source_fails() {
    __xt_shell
    run 'shlibs.export no.such.thing "$XT_SHELL" "$TEST_DIR/x"'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "no such module or script"
}

test_deprecated_is_not_bundled() {
    run 'shlibs.export math.round bash out'
    assert_eq 1 "$RC"
    printf '%s\n' '#!/bin/sh' ". \"$TEST_ROOT/shlibs\"" 'shlibs.import math.round' > "$TEST_DIR/old"
    run 'shlibs.export "$TEST_DIR/old" bash out'
    assert_eq 0 "$RC"
    assert_contains "$ERR" 'math.round: deprecated, not bundled'
    fs.file.read out text
    case $text in *'deprecated/math'*) fail 'a deprecated file is in the bundle' ;; esac
}

test_usage_errors() {
    assert_rc 2 'shlibs.export str.upper fish "$TEST_DIR/x" 2>/dev/null'
    assert_rc 2 'shlibs.export str.upper bash'
}

test_tool_command() {
    __xt_shell
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" export str/upper "$XT_SHELL" "$TEST_DIR/u"'
    assert_eq 0 "$RC" "$ERR"
    run '"$TEST_SHELL_CMD" "$TEST_DIR/u" q'
    assert_eq Q "$OUTL"
}

# ---- performance ------------------------------------------------------------

# A whole export reads and quotes a hundred files or more (about 1.5 s for cmd.curl in bash 5): too
# slow to repeat, so the budget covers the per-line scan that every file goes through.
test_perf() {
    t='shlibs.import data.map.get data.map.set
. "${SHLIBS_LIB}/a/b.bash"
x() { echo hi; }'
    assert_perf 2500 50 '__shlibs_export_scan "$t" m d f y'
}
