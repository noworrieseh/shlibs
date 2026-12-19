# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log
# import: setting.reset
# import: setting.set

# Loggers: what SHLIBS_LOG's @NAME=TARGET sections and the log.timestamp setting do (lib/log/_common).

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; setting.reset log.timestamp; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; setting.reset log.timestamp; exec 9>&-; }


__data_array_zz_t() { log.debug "array debug"; log.info "array info"; }

test_file_logger_has_its_own_levels() {
    SHLIBS_LOG="warn @f=file:$TEST_DIR/f.log debug"
    run 'log.info one; log.debug two; log.trace three'
    assert_empty "$ERR" "stderr is at warn"
    assert_contains "$(cat "$TEST_DIR/f.log")" "INFO"
    assert_contains "$(cat "$TEST_DIR/f.log")" "one"
    assert_contains "$(cat "$TEST_DIR/f.log")" "two"
    case $(cat "$TEST_DIR/f.log") in *three*) fail "trace reached a debug logger" ;; esac
}

test_file_is_appended() {
    printf 'old\n' > "$TEST_DIR/f.log"
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log info"
    log.info new
    assert_eq 2 "$(wc -l < "$TEST_DIR/f.log" | tr -d ' ')"
    assert_eq old "$(head -n 1 "$TEST_DIR/f.log")"
}

test_path_with_encoded_space_and_percent() {
    SHLIBS_LOG="off @f=file:$TEST_DIR/a%20b%25.log info"
    log.info spaced
    assert_file "$TEST_DIR/a b%.log"
}

test_fd_logger() {
    exec 9>"$TEST_DIR/fd.log"
    SHLIBS_LOG="off @f=fd:9 error"
    log.error to-fd
    log.warn not-to-fd
    assert_contains "$(cat "$TEST_DIR/fd.log")" "to-fd"
    case $(cat "$TEST_DIR/fd.log") in *not-to-fd*) fail "warn reached an error logger" ;; esac
}

test_one_line_reaches_every_logger() {
    SHLIBS_LOG="info @a=file:$TEST_DIR/a.log info @b=file:$TEST_DIR/b.log info"
    run 'log.info everywhere'
    assert_contains "$ERR" everywhere
    assert_contains "$(cat "$TEST_DIR/a.log")" everywhere
    assert_contains "$(cat "$TEST_DIR/b.log")" everywhere
}

test_rules_per_logger() {
    skip_on dash "rules need the caller's name (the portable default has none)" && return 0
    SHLIBS_LOG="warn data.array=info @f=file:$TEST_DIR/f.log off data.array=debug"
    run '__data_array_zz_t'
    assert_contains "$ERR" "array info"
    case $ERR in *"array debug"*) fail "stderr took the file logger's rule" ;; esac
    assert_contains "$(cat "$TEST_DIR/f.log")" "array debug"
}

test_at_stderr_returns_to_stderr() {
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log error @stderr info"
    run 'log.info back'
    assert_contains "$ERR" back
    case $(cat "$TEST_DIR/f.log" 2>/dev/null) in *back*) fail "info reached the error logger" ;; esac
}

test_shlibs_debug_is_only_stderr() {
    SHLIBS_DEBUG=1
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log warn"
    run 'log.debug dbg'
    assert_contains "$ERR" dbg
    case $(cat "$TEST_DIR/f.log" 2>/dev/null) in *dbg*) fail "SHLIBS_DEBUG raised a file logger" ;; esac
}

test_no_timestamp_by_default() {
    SHLIBS_LOG=info
    run 'log.info plain'
    case $ERR in INFO*) ;; *) fail "no log.timestamp, but the line does not start with its level: $ERR" ;; esac
}

test_timestamp_setting() {
    SHLIBS_LOG=info
    setting.set log.timestamp '%Y-%m-%dT%H:%M:%S.%3f'
    run 'log.info stamped'
    assert_match "$ERR" '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3} INFO '
    assert_contains "$ERR" stamped
}

test_timestamp_is_the_same_for_every_logger() {
    SHLIBS_LOG="info @f=file:$TEST_DIR/f.log info"
    setting.set log.timestamp '%H:%M:%S.%9f'
    run 'log.info same'
    assert_eq "${ERR%
}" "$(cat "$TEST_DIR/f.log")"
}

test_empty_timestamp_disables_it() {
    SHLIBS_LOG=info
    setting.set log.timestamp '%H'
    setting.set log.timestamp ''
    run 'log.info none'
    case $ERR in INFO*) ;; *) fail "an empty log.timestamp still stamped: $ERR" ;; esac
}

test_local_scopes_the_timestamp() {
    SHLIBS_LOG=info
    __t_log_scoped() { local SHLIBS_CFG_log_timestamp='%Y'; log.info inner; }
    run '__t_log_scoped; log.info outer'
    assert_match "$ERR" '^[0-9]{4} INFO'
    case $ERR in *"
INFO"*outer*) ;; *) fail "outer line was stamped: $ERR" ;; esac
}


test_bad_sections_are_reported_and_skipped() {
    SHLIBS_LOG="info @x=Bad:1 trace @y trace @bad-name=console trace @stderr=fd:2"
    run 'log.debug hidden; log.info shown'
    assert_contains "$ERR" 'bad target in "@x=Bad:1"'
    assert_contains "$ERR" 'unknown logger in "@y"'
    assert_contains "$ERR" 'bad logger name in "@bad-name=console"'
    assert_contains "$ERR" "stderr logger is always a console logger"
    assert_contains "$ERR" shown
    case $ERR in *hidden*) fail "a bad section's entries were applied: $ERR" ;; esac
}

test_unwritable_target_is_reported_once() {
    SHLIBS_LOG="off @q=file:$TEST_DIR/no/such/dir/x.log info"
    run 'log.info a; log.info b; echo rc=$?'
    assert_eq rc=0 "$OUTL"
    assert_eq "WARN log: cannot write to logger q (file:$TEST_DIR/no/such/dir/x.log)" "${ERR%
}"
}

test_unregistered_type_is_reported_once_then_used() {
    SHLIBS_LOG="off @m=mem info"
    run 'log.info a; log.info b'
    assert_eq "WARN log: no logger type registered for logger m (mem)" "${ERR%
}"
    __t_mem=
    __t_mem_write() { __t_mem="${__t_mem}[$1]$2;"; }
    log.register mem __t_mem_write
    log.info c
    case $__t_mem in "[]INFO "*"c;") ;; *) fail "the registered writer did not get the line: $__t_mem" ;; esac
}

test_writer_gets_the_decoded_argument() {
    __t_arg=
    __t_arg_write() { __t_arg=$1; }
    log.register argt __t_arg_write
    SHLIBS_LOG="off @a=argt:x%20y%25z:w info"
    log.info hi
    assert_eq "x y%z:w" "$__t_arg"
    log.target a v
    assert_eq "argt:x y%z:w" "$v"
}

test_builtin_types_are_registered() {
    log.types v
    assert_eq "console file fd" "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log off"
    assert_perf 50 1000 'log.debug hello' 'silent, two loggers'
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log info"
    assert_perf 250 200 'log.info hello' 'to a file'
    local n=0
    assert_perf 2500 100 'n=$((n+1)); SHLIBS_LOG="info net=debug @f=file:/tmp/x.log trace data.array=off $n=info"; __log_parse 2>/dev/null' 'parse SHLIBS_LOG'
}
