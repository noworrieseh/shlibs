# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; }
teardown() { SHLIBS_LOG=; }

__t_reg_write() { __t_reg_seen="$1|$2"; }

test_register_and_use() {
    log.register regt __t_reg_write
    SHLIBS_LOG="off @r=regt:arg info"
    log.info hello
    assert_contains "$__t_reg_seen" "arg|"
    assert_contains "$__t_reg_seen" "hello"
    log.types v
    assert_contains "$v" regt
}

test_register_again_replaces() {
    __t_reg_other() { __t_reg_seen=other; }
    log.register regt __t_reg_write
    log.register regt __t_reg_other
    SHLIBS_LOG="off @r=regt info"
    log.info x
    assert_eq other "$__t_reg_seen"
    log.types v
    case " $v " in *" regt "*" regt "*) fail "listed twice: $v" ;; esac
}

test_usage() {
    assert_rc 2 'log.register'
    assert_rc 2 'log.register onlylabel'
    assert_rc 2 'log.register Bad __t_reg_write'
    assert_rc 2 'log.register 9x __t_reg_write'
    assert_rc 2 'log.register ok "not a name"'
}

test_perf() {
    assert_perf 100 500 'log.register regt __t_reg_write'
}
