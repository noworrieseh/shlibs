# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.try
# import: ext.tool.date.format
# import: ext.tool.perl.format
# import: ext.tool.python3.format
# import: ext.tool.date.avail
# import: ext.tool.perl.avail
# import: ext.tool.python3.avail

# ext.try is the loop behind the ext.time functions; it is tested here through ext.tool.TOOL.format,
# which every tool library has.  The stubs print D, P or Y and leave a file when they run.

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_tools_are_tried_in_the_order_given() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'echo P'
    _stub_tool python3 'echo Y'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'python3 perl date' 1700000000 '%Y' a
    __ext_try format 'date perl python3' 1700000000 '%Y' b
    PATH=$_p
    assert_eq Y "$a"
    assert_eq P "$b"
}

test_a_tool_that_answers_ends_the_search() {
    _stub_tool date 'echo D'
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo P"
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date perl' 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq D "$v"
    assert_no_file "$TEST_DIR/perl.ran"
}

test_a_missing_tool_is_skipped() {
    _stub_tool perl 'echo P'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date perl' 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq P "$v"
}

test_status_1_when_no_tool_answers() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date perl' 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

# Status 2 (a bad OUTVAR name, say) is a usage error: no later tool can fix it, so none is started.
test_status_2_is_returned_at_once() {
    _stub_tool date 'echo D'
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo P"
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date perl' 1700000000 '%Y' 1bad; _rc=$?
    PATH=$_p
    assert_eq 2 "$_rc"
    assert_no_file "$TEST_DIR/perl.ran"
}

test_arguments_with_spaces_arrive_unchanged() {
    _stub_tool date "printf '%s|' \"\$@\" > '$TEST_DIR/args'; echo D"
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date' -u 1700000000 '%Y  %m' v
    PATH=$_p
    assert_eq '-u|-d|@1700000000|+%Y  %m|' "$(cat "$TEST_DIR/args")"
}

# (a tool function that returns 3 first appears with ext.tool.sed.groups; its test covers the stop on 3)

test_status_1_goes_on_to_the_next_tool() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'echo P'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_try format 'date perl' 1700000000 '%Y' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq P "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _stub_tool date 'echo D'
    _p=$PATH; PATH=$TEST_DIR/bin
    assert_perf 25000 20 '__ext_try format date 1700000000 %Y t'
    PATH=$_p
}
