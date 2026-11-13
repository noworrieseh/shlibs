# import: shlibs.log

test_silent_when_debug_is_off() {
    SHLIBS_DEBUG=0
    run 'shlibs.log hello'
    assert_empty "$ERR"
    assert_empty "$OUT"
}

test_writes_to_stderr_when_debug_is_on() {
    SHLIBS_DEBUG=1
    run 'shlibs.log hello world'
    assert_contains "$ERR" "hello world"
    assert_empty "$OUT" "nothing on stdout"
}
