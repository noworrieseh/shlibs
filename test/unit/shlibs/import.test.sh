# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log.debug

test_shlibs_log_is_not_imported_by_the_core() {
    assert_fails 'shlibs.hasmodule shlibs.log'
    assert_ok 'shlibs.hasmodule log.debug'
}

test_import_makes_the_module_available() {
    assert_rc 1 'shlibs.hasmodule sys.os'
    shlibs.import sys.os
    assert_ok 'shlibs.hasmodule sys.os'
}

test_import_a_whole_library() {
    shlibs.import shell
    assert_ok 'shlibs.hasmodule shell.isbash'
    assert_ok 'shlibs.hasmodule shell.iszsh'
}

test_import_several_at_once() {
    shlibs.import sys.os sys.nproc
    assert_ok 'shlibs.hasmodule sys.os'
    assert_ok 'shlibs.hasmodule sys.nproc'
}

test_importing_twice_is_harmless() {
    shlibs.import sys.os
    run 'shlibs.import sys.os'
    assert_eq 0 "$RC"
    assert_ok 'shlibs.hasmodule sys.os'
}

# A module whose alias exists is not sourced again: replace the function after the first import, and
# the replacement survives the second.
test_a_module_is_sourced_once() {
    shlibs.import sys.os
    __sys_os() { echo probe; }
    shlibs.import sys.os
    assert_out probe 'sys.os'
}

# A library's __init__ runs again, but imports only what is missing
test_reimporting_a_library_keeps_loaded_modules() {
    shlibs.import shell
    __shell_isbash() { echo probe; }
    shlibs.import shell
    assert_out probe 'shell.isbash'
}

# sys.arch.info is imported by several sys.arch modules: once is enough
test_shared_dependency_is_sourced_once() {
    shlibs.import sys.arch.info
    __sys_arch_info() { echo probe; }
    shlibs.import sys.arch
    assert_out probe 'sys.arch.info'
}

# The shlibs bootstrap's aliases (log, install, import) are replaced by the first import of each,
# which shlibs/__init__ does at start-up: none is left over.
test_bootstrap_list_is_empty_after_start_up() {
    case $__shlibs_bootstrapped in
        *[!\ ]*) fail "still bootstrapped: [$__shlibs_bootstrapped]" ;;
    esac
    return 0
}

# A name that cannot be an alias is not looked up as one: ksh93 ends the script when the special builtin
# alias fails on it (the harness used to die on an `# import:` line naming two modules)
test_a_name_that_cannot_be_an_alias_does_not_end_the_script() {
    assert_out alive "shlibs.import 'a b' '' 'x;y'; echo alive"
}

# A listed alias is replaced once, then skipped like any other.
test_a_bootstrapped_module_is_replaced_once() {
    __shlibs_hasfunc() { echo probe; }
    __shlibs_bootstrapped=' shlibs.hasfunc '
    shlibs.import shlibs.hasfunc
    run '__shlibs_hasfunc'
    [ "$OUTL" = probe ] && fail "the bootstrapped version was not replaced"
    assert_eq ' ' "$__shlibs_bootstrapped"
    __shlibs_hasfunc() { echo probe; }
    shlibs.import shlibs.hasfunc
    run '__shlibs_hasfunc'
    [ "$OUTL" = probe ] || fail "replaced a second time"
    return 0
}

test_unknown_library_reports_failure() {
    xfail_on "all" "import returns 0 even when the library does not exist"
    assert_fails 'shlibs.import no.such.library'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    shlibs.import str.upper
    assert_perf 2500 50 'shlibs.import str.upper' 're-import a module (skipped: already sourced)'
}
