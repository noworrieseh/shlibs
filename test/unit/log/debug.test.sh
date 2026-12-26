# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log
# import: shlibs.log

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

# which SHLIBS_LOG levels print it: off error warn info debug trace -> n n n n y y
test_levels() {
    local l want
    set -- n n n n y y
    for l in off error warn info debug trace; do
        want=$1; shift
        SHLIBS_LOG=$l
        run 'log.debug hello world'
        assert_empty "$OUT" "nothing on stdout at $l"
        if [ "$want" = y ]; then
            assert_contains "$ERR" "DEBUG" "prints at $l"
            assert_contains "$ERR" "hello world" "message at $l"
        else
            assert_empty "$ERR" "silent at $l"
        fi
    done
}

# no SHLIBS_LOG: the default is warn
test_default_is_warn() {
    unset SHLIBS_LOG
    run 'log.debug hello'
    set -- n n n n y y
    if [ "$3" = y ]; then assert_contains "$ERR" "DEBUG"; else assert_empty "$ERR"; fi
}

# SHLIBS_DEBUG=1 raises the default to at least debug
test_shlibs_debug() {
    SHLIBS_DEBUG=1
    SHLIBS_LOG=off
    run 'log.debug hello'
    if [ y = y ]; then assert_contains "$ERR" "DEBUG"; else assert_empty "$ERR"; fi
}

# a changed SHLIBS_LOG is picked up on the next call
test_change_is_seen() {
    SHLIBS_LOG=off
    run 'log.debug one'
    assert_empty "$ERR"
    SHLIBS_LOG=trace
    run 'log.debug two'
    assert_contains "$ERR" "two"
}

# a log line keeps the caller's status, printed or not
test_keeps_status() {
    SHLIBS_LOG=trace
    assert_rc 3 '(exit 3); log.debug x 2>/dev/null'
    SHLIBS_LOG=off
    assert_rc 3 '(exit 3); log.debug x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    SHLIBS_LOG=off
    assert_perf 50 1000 'log.debug hello' 'silent'
    # zsh names eval'd code "(eval)", which is not cached: this is the uncached path there
    SHLIBS_LOG="off net.tls=trace data.array=info"
    log.debug warm-up
    assert_perf 250 1000 'log.debug hello' 'silent, rules for other libraries'
    SHLIBS_LOG=trace
    assert_perf 250 500 'log.debug hello 2>/dev/null' 'printed'
}

# ---- what every level shares (lib/log/_common) --------------------------------

__t_log_caller() { log.debug "from a function"; }

# stand-ins for library functions: data.array is a library directory, data.array.zz_t is not a file
__data_array_zz_t() { log.debug "array zz_t"; }
__data_array_zz_u() { log.debug "array zz_u"; }
__data_map_zz_t() { log.debug "map zz_t"; }

test_caller_name() {
    skip_on dash "the portable default does not name the caller (dash has no call stack)" && return 0
    SHLIBS_LOG=debug
    run '__t_log_caller'
    assert_contains "$ERR" "DEBUG __t_log_caller: from a function"
}

test_library_rule() {
    skip_on dash "rules need the caller's name (the portable default has none)" && return 0
    SHLIBS_LOG="warn data.array=debug"
    run '__data_array_zz_t; __data_map_zz_t; __t_log_caller'
    assert_contains "$ERR" "array zz_t"
    case $ERR in *"map zz_t"*|*"from a function"*) fail "rule leaked outside data.array: $ERR" ;; esac
}

test_function_rule_beats_library_rule() {
    skip_on dash "rules need the caller's name (the portable default has none)" && return 0
    SHLIBS_LOG="data.array=off data.array.zz_t=debug"
    run '__data_array_zz_t; __data_array_zz_u'
    assert_contains "$ERR" "array zz_t"
    case $ERR in *"array zz_u"*) fail "data.array=off ignored: $ERR" ;; esac
}

test_rule_can_silence_and_order_does_not_matter() {
    skip_on dash "rules need the caller's name (the portable default has none)" && return 0
    SHLIBS_LOG="data.array.zz_t=off debug"
    run '__data_array_zz_t; __data_array_zz_u'
    assert_contains "$ERR" "array zz_u"
    case $ERR in *"array zz_t"*) fail "data.array.zz_t=off ignored: $ERR" ;; esac
}

test_library_rule_covers_its_init() {
    skip_on dash "rules need the caller's name (the portable default has none)" && return 0
    SHLIBS_LOG="net.ip=debug"
    run 'shlibs.import net.ip'
    assert_contains "$ERR" "DEBUG net/ip/__init__: Entered"
}

test_dash_uses_the_default_only() {
    case $TEST_SHELL in dash) ;; *) return 0 ;; esac
    SHLIBS_LOG="off data.array=debug"
    run '__data_array_zz_t'
    assert_empty "$ERR"
}

test_bad_entries_are_reported_and_skipped() {
    SHLIBS_LOG="debug data.array=loud .x=info a..b=info"
    run 'log.debug still on'
    assert_contains "$ERR" 'unknown level in "data.array=loud"'
    assert_contains "$ERR" 'bad name in ".x=info"'
    assert_contains "$ERR" 'bad name in "a..b=info"'
    assert_contains "$ERR" "still on"
}

test_extra_spaces() {
    SHLIBS_LOG="   info    "
    run 'log.info spaced'
    assert_contains "$ERR" "spaced"
}

test_message_is_verbatim() {
    SHLIBS_LOG=debug
    run 'log.debug -n "a\nb\tc" %s'
    assert_contains "$ERR" '-n a\nb\tc %s'
}

test_unset_variables_under_nounset() {
    run '(set -u; unset SHLIBS_DEBUG SHLIBS_LOG; log.debug x; log.warn w; echo ok)'
    assert_eq ok "$OUTL"
    assert_contains "$ERR" "WARN"
}

test_deprecated_shlibs_log_forwards_here() {
    SHLIBS_LOG=debug
    run 'shlibs.log via shlibs'
    assert_contains "$ERR" "DEBUG"
    assert_contains "$ERR" "via shlibs"
}

# ---- the caller's name is read at each call (ksh93 names it through an alias: lib/log/_common.ksh) ----

# a function with a `local` line runs as NAME__sk under ksh93 (shlibs.source's wrapper): the name is NAME
__t_log_local() { local x=1; log.debug "with local $x"; }

test_caller_name_of_a_function_with_local() {
    skip_on dash "the portable default does not name the caller" && return 0
    SHLIBS_LOG=debug
    run '__t_log_local'
    assert_contains "$ERR" "DEBUG __t_log_local: with local 1"
    case $ERR in *__sk*) fail "the wrapper's suffix shows: $ERR" ;; esac
}

# a call from a function outside a library is not given the name of an earlier caller
test_caller_is_not_stale() {
    skip_on dash "the portable default does not name the caller" && return 0
    SHLIBS_LOG="off data.array=debug"
    run '__t_log_caller; __data_array_zz_t; __t_log_caller; __data_array_zz_u'
    assert_contains "$ERR" "array zz_t"
    assert_contains "$ERR" "array zz_u"
    case $ERR in *"from a function"*) fail "a rule for data.array reached a function outside it: $ERR" ;; esac
}

# under set -u, the top level (no function: ${.sh.fun} is unset in ksh93) is not an unbound variable
test_caller_name_under_nounset() {
    SHLIBS_LOG=debug
    run '(set -u; __t_log_caller; log.debug top; echo ok)'
    assert_eq ok "$OUTL"
    assert_contains "$ERR" "top"
}
