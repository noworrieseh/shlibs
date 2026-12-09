# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.children
# import: io.fd.open
# import: io.fd.close
# import: ext.fs.mkfifo

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

# _tree: three levels in the background: a sh (_root), a sh under it, and a sleep under that (_leaf), whose id the inner sh
# writes to a FIFO this shell holds, so all three exist when the read returns.  _untree ends them: the sleep, after which
# both shells' waits return.
_tree() {
    ext.fs.mkfifo "$TEST_DIR/id"
    io.fd.open _id rw "$TEST_DIR/id"
    sh -c 'sh -c "sleep 30 & printf \"%s\\n\" \"\$!\" >\"\$1\"; wait" tree-inner "$1" & wait' tree-root "$TEST_DIR/id" &
    _root=$!
    t_track "$_root"
    IFS= read -r _leaf <&"$_id"
    t_track "$_leaf"
    io.fd.close "$_id"
}
_untree() {
    kill "$_leaf" 2>/dev/null
    wait "$_root" 2>/dev/null
}

test_the_children_of_a_process_and_r_for_all_below_it() {
    _tree
    ext.proc.children "$_root" _d; _rc=$?
    ext.proc.children -r "$_root" _r; _rcr=$?
    _untree
    assert_eq 00 "$_rc$_rcr"
    case $_d in ''|*' '*) fail "one child wanted: $_d" ;; esac
    [ "$_d" != "$_leaf" ] || fail "the grandchild is listed as a child"
    assert_eq "$_d $_leaf" "$_r"
}

test_a_tree_listed_in_any_order_is_found_whole() {
    local SHLIBS_CFG_ext_proc_children=ps
    _stub_tool ps 'printf "    1     0\n    2    30\n    5    20\n   20     1\n   30     5\n   31     7\n"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.children 1 _d
    ext.proc.children -r 1 _r
    PATH=$_p
    assert_eq 20 "$_d"
    assert_eq '20 5 30 2' "$_r"
}

test_no_children_is_status_1_and_outvar_cleared() {
    sleep 30 &
    _s=$!
    t_track "$_s"
    _o=old
    ext.proc.children "$_s" _o; _rc=$?
    kill "$_s" 2>/dev/null; wait "$_s" 2>/dev/null
    assert_eq 1 "$_rc"
    assert_eq '' "$_o"
}

test_status_2_and_no_process_for_bad_arguments() {
    local SHLIBS_CFG_ext_proc_children=ps
    _stub_tool ps 'echo 1 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.children; _a=$?
    ext.proc.children 1x; _b=$?
    ext.proc.children 1 1bad; _c=$?
    ext.proc.children 1 v extra; _d=$?
    ext.proc.children -x 1; _e=$?
    ext.proc.children -r; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    ! _ran ps || fail "ps was started for a bad argument"
}

test_status_3_when_no_tool_can_list() {
    mkdir -p "$TEST_DIR/empty"
    local SHLIBS_CFG_ext_proc_children=ps
    _p=$PATH; PATH=$TEST_DIR/empty; _o=old
    ext.proc.children 1 _o; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # one ps -A (about 11 ms on macOS with 650 processes), then two passes of the walk in the shell (about 8 ms in bash)
    assert_perf 100000 20 'ext.proc.children -r "$$" t'
}
